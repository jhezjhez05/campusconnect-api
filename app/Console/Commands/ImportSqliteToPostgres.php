<?php

namespace App\Console\Commands;

use Illuminate\Console\Command;
use Illuminate\Support\Facades\DB;
use PDO;
use RuntimeException;
use Throwable;

class ImportSqliteToPostgres extends Command
{
    protected $signature = 'data:import-sqlite
        {source : Path to a backed-up SQLite database file}
        {--connection=pgsql : Destination Laravel database connection}';

    protected $description = 'Copy records from SQLite into an empty PostgreSQL database without modifying the source';

    public function handle(): int
    {
        $sourcePath = $this->argument('source');

        if (! extension_loaded('pdo_sqlite') || ! is_file($sourcePath)) {
            $this->error('A readable SQLite file and the PDO SQLite extension are required.');

            return self::FAILURE;
        }

        $connection = $this->option('connection');
        $destination = DB::connection($connection);

        if ($destination->getDriverName() !== 'pgsql') {
            $this->error('The destination connection must use PostgreSQL.');

            return self::FAILURE;
        }

        $source = new PDO('sqlite:'.$sourcePath, null, null, [
            PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
            PDO::SQLITE_ATTR_OPEN_FLAGS => PDO::SQLITE_OPEN_READONLY,
        ]);

        $tables = $source->query(
            "SELECT name FROM sqlite_master WHERE type = 'table' AND name NOT LIKE 'sqlite_%' ORDER BY name"
        )->fetchAll(PDO::FETCH_COLUMN);
        $tables = array_values(array_filter($tables, fn (string $table) => $table !== 'migrations'));

        if ($tables === []) {
            $this->error('No application tables were found in the SQLite source.');

            return self::FAILURE;
        }

        foreach ($tables as $table) {
            if (! $destination->getSchemaBuilder()->hasTable($table)) {
                $this->error("Destination table [{$table}] is missing. Run Laravel migrations on the empty PostgreSQL database first.");

                return self::FAILURE;
            }

            if ($destination->table($table)->exists()) {
                $this->error("Destination table [{$table}] is not empty. Refusing to import to prevent overwrites or duplicates.");

                return self::FAILURE;
            }
        }

        $dataCommitted = false;

        try {
            $orderedTables = $this->orderByForeignKeys($source, $tables);
            $destination->beginTransaction();

            foreach ($orderedTables as $table) {
                $statement = $source->query('SELECT * FROM "'.str_replace('"', '""', $table).'"');
                $count = 0;
                $batch = [];

                while (($row = $statement->fetch(PDO::FETCH_ASSOC)) !== false) {
                    $batch[] = $row;

                    if (count($batch) === 500) {
                        $destination->table($table)->insert($batch);
                        $count += count($batch);
                        $batch = [];
                    }
                }

                if ($batch !== []) {
                    $destination->table($table)->insert($batch);
                    $count += count($batch);
                }

                $destinationCount = $destination->table($table)->count();
                if ($destinationCount !== $count) {
                    throw new RuntimeException("Imported row count mismatch for [{$table}].");
                }

                $this->line("Imported {$count} rows from {$table}.");
            }

            $destination->commit();
            $dataCommitted = true;
            $this->resetSequences($destination, $orderedTables);
        } catch (Throwable $exception) {
            if ($destination->transactionLevel() > 0) {
                $destination->rollBack();
            }

            report($exception);
            $this->error($dataCommitted
                ? 'Data was imported, but sequence reset failed. Do not rerun the import; check the Laravel log and reset affected PostgreSQL sequences.'
                : 'Import failed and the PostgreSQL data transaction was rolled back. Check the Laravel log for details.');

            return self::FAILURE;
        }

        $this->info('Import completed. The SQLite source file was opened read-only and left unchanged.');

        return self::SUCCESS;
    }

    /** @param list<string> $tables @return list<string> */
    private function orderByForeignKeys(PDO $source, array $tables): array
    {
        $dependencies = array_fill_keys($tables, []);

        foreach ($tables as $table) {
            $foreignKeys = $source->query('PRAGMA foreign_key_list('.$source->quote($table).')')
                ->fetchAll(PDO::FETCH_ASSOC);

            foreach ($foreignKeys as $foreignKey) {
                $parent = $foreignKey['table'];
                if (isset($dependencies[$parent])) {
                    $dependencies[$table][] = $parent;
                }
            }
        }

        $ordered = [];
        while ($dependencies !== []) {
            $ready = array_keys(array_filter($dependencies, fn (array $parents) => $parents === []));

            if ($ready === []) {
                throw new RuntimeException('Foreign-key cycle detected among SQLite tables.');
            }

            foreach ($ready as $table) {
                $ordered[] = $table;
                unset($dependencies[$table]);
            }

            foreach ($dependencies as &$parents) {
                $parents = array_values(array_diff($parents, $ready));
            }
            unset($parents);
        }

        return $ordered;
    }

    /** @param list<string> $tables */
    private function resetSequences($destination, array $tables): void
    {
        $schema = config('database.connections.'.$destination->getName().'.search_path', 'public');

        foreach ($tables as $table) {
            $sequence = $destination->selectOne(
                'SELECT pg_get_serial_sequence(?, ?) AS sequence',
                [$schema.'.'.$table, 'id']
            )->sequence ?? null;

            if ($sequence === null) {
                continue;
            }

            $maxId = $destination->table($table)->max('id');
            $destination->select('SELECT setval(?::regclass, ?, ?)', [
                $sequence,
                $maxId ?? 1,
                $maxId !== null,
            ]);
        }
    }
}