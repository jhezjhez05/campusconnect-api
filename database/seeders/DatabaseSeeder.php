<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;

class DatabaseSeeder extends Seeder
{
    public function run(): void {
        if (app()->isProduction()) {
            throw new \RuntimeException('Demo seeders are disabled in production.');
        }

        $this->call([
            UserSeeder::class,
            AnnouncementSeeder::class,
            EventSeeder::class,
            ScheduleSeeder::class,
            NotificationSeeder::class,
        ]);
    }
}