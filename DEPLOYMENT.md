# CampusConnect Cloud Deployment

This guide deploys the existing Laravel API and Flutter Web client together to one Render Web Service and uses Supabase PostgreSQL Session Pooler. Laravel Sanctum remains the application's authentication system. Do not put database credentials, `APP_KEY`, Supabase service-role keys, or passwords in Flutter/Vercel variables.

## Before Deployment

- The current Composer lock resolves Laravel Framework `12.77.0`. Laravel 12 security fixes end February 24, 2027; Laravel 13 is available. Upgrade and test Laravel 13 before public launch rather than exposing this app close to Laravel 12's security-support end date. No framework upgrade is made in this change.
- The migrations use Laravel schema-builder types, foreign IDs, dates, and timestamps. PostgreSQL maps the `enum` columns to constrained string columns; the unsigned tiny/integer fields become supported PostgreSQL integer types. The schedule weekday `CASE` ordering is portable. No SQLite-only query syntax or SQLite-specific seeder SQL was found.
- `APP_DEBUG` must remain `false` in Render. The root `.env` is not part of this source tree's Git repository (there is no `.git` directory here); verify your eventual Git repository's index before pushing and rotate any credentials that were ever committed.
- Student Hive cache records are AES-encrypted and opened only after the current admin session is checked. On Flutter Web the existing `flutter_secure_storage` plugin uses an experimental WebCrypto implementation; this reduces exposure of stored bytes but does not defend against same-origin script compromise or an active administrator's browser session. Keep Vercel HTTPS/security headers enabled and avoid caching student records on shared or untrusted devices.
- Take and verify backups before importing production records. Run all commands first against a new Supabase project or a separate empty database.

## 1. Supabase PostgreSQL

1. Create a Supabase project and set a strong database password.
2. In **Connect**, select **Session pooler** and record the host, port, database, and username shown there. Session Pooler commonly uses port `5432`, database `postgres`, and a username containing the project reference; use the exact values shown for your project.
3. Keep the Supabase database password private. Do not use the Supabase `anon` key or `service_role` key in Laravel or Flutter for database connectivity.
4. The Render configuration below enforces `DB_SSLMODE=require`. Supabase's pooler endpoint uses TLS.
5. Leave this database empty until its schema has been created by Laravel migrations. Do not import data into a database with existing application rows.

## 2. Render Laravel API

1. Create a Render **Web Service** from the GitHub repository. Select the repository root as the root directory and Docker as the runtime; `render.yaml` and `Dockerfile` are included.
2. Generate an application key locally with `php artisan key:generate --show`. Paste its output directly into Render's secret `APP_KEY` field. Never put it in GitHub or Vercel. Changing it later invalidates encrypted Laravel data and existing sessions.
3. Set these Render environment variables (the Blueprint marks secrets as unsynced):

   - `APP_ENV=production`
   - `APP_DEBUG=false`
   - `APP_KEY=<generated Laravel key>`
   - `APP_URL=https://<your-render-service>.onrender.com`
   - `DB_CONNECTION=pgsql`
   - `DB_HOST=<Supabase Session Pooler host>`
   - `DB_PORT=<Session Pooler port>`
   - `DB_DATABASE=<database from Supabase Connect>`
   - `DB_USERNAME=<pooler username from Supabase Connect>`
   - `DB_PASSWORD=<Supabase database password>`
   - `DB_SSLMODE=require`
   - `DB_SCHEMA=public`
   - `CORS_ALLOWED_ORIGINS=https://<your-vercel-domain>,https://<your-project>.vercel.app`
   - `SESSION_DRIVER=database`
   - `CACHE_STORE=database`
   - `QUEUE_CONNECTION=database`

4. After the Render service is built, open its Shell and run `php artisan migrate --force`. This creates tables only; do not run `migrate:fresh`, `db:wipe`, or reset commands. `render.yaml` deliberately does not run migrations at every startup.
5. In Render Shell, run `php artisan admin:create` to create the first administrator. Enter a unique email and a strong password at the hidden prompts. The command refuses to create another admin once one exists. Do not run `php artisan db:seed` in production: the sample seeders contain publicly known demo passwords, and production seeding is blocked.
6. Check `https://<your-render-service>.onrender.com/up` and `/api/v1/health`. Keep the Render API HTTPS-only.
7. To deploy later migrations, use Render Shell and run `php artisan migrate --force` after taking a database backup.

## 3. Safe SQLite Record Import

The importer reads the selected SQLite file read-only, preserves primary/foreign-key IDs, follows foreign-key dependency order, batches rows, checks copied row counts, and refuses if any destination application table already contains records. It skips SQLite's `migrations` table because Laravel migrations must be run independently against PostgreSQL first. A failed data transaction is rolled back; the source SQLite file is never modified.

1. Make a separate backup of the SQLite database. With the app stopped, copy `database/database.sqlite`; alternatively use SQLite's `.backup` command to create a different backup file. Keep the original unchanged and verify the backup opens.
2. Back up the Supabase database as well. Use a fresh project or a separately provisioned empty database for the first import.
3. Make the SQLite backup available to a local deployment checkout that has `pdo_sqlite`, `pdo_pgsql`, and access to the Supabase Session Pooler. Set local environment variables to point to that target PostgreSQL database; never save production values into tracked files.
4. Run `php artisan migrate --force` against the empty PostgreSQL database.
5. Run `php artisan data:import-sqlite /absolute/path/to/database-backup.sqlite`. Do not use a non-empty destination; the command will refuse. It does not import the source `migrations` table.
6. Compare the command's per-table counts with the SQLite backup and verify representative users, roles, announcements, events, RSVPs, schedules, notifications, and student records before switching production traffic.
7. Retain the SQLite backup unchanged until the PostgreSQL data is verified and separately backed up. If any verification fails, stop and restore from backups; do not overwrite or reset either database.

The importer does not automatically transfer uploaded files or storage assets; back those up and copy them separately if the current project uses them.

## 4. GitHub Secrets

1. Create or connect the GitHub repository. This workspace currently has no Git metadata, so initialize/connect it only after confirming the intended repository and reviewing the staged file list.
2. Keep `.env`, `.env.*` (except `.env.example`), `vendor`, local SQLite files, and build outputs untracked. The root `.gitignore` and `.dockerignore` exclude these.
3. Review with `git status --short` and `git diff --cached --name-only` before every push. Never stage `.env` or database backups.
4. If any secret was previously pushed, rotate it at its provider; deleting the file from a later commit does not erase it from Git history.

## 5. Alternative Vercel Flutter Web Deployment

Render-only deployment is the primary setup. Vercel can remain optional and is not required for this application to work online.

1. Import the same GitHub repository into Vercel. Set the project root to the repository root; `vercel.json` selects the Flutter build script and routes browser paths to `index.html` for GoRouter deep links.
2. In Vercel Project Settings > Environment Variables, set:

   - `FLUTTER_VERSION=<a pinned stable Flutter release tag compatible with flutter_app/pubspec.yaml>`
   - `API_BASE_URL=https://<your-render-service>.onrender.com/api`

   `API_BASE_URL` is public client configuration, not a secret. Do not add Supabase credentials, `APP_KEY`, Laravel passwords, or privileged Supabase keys to Vercel.

3. Add variables to the Preview and Production environments as appropriate. For a different Preview API, add that preview origin to Render's `CORS_ALLOWED_ORIGINS` too.
4. Deploy. The build script checks the required variables, installs the pinned Flutter release, runs `flutter pub get`, and builds release Web with `--dart-define=API_BASE_URL=...`.
5. Add the final Vercel production and preview domains to Render `CORS_ALLOWED_ORIGINS`, comma-separated, then redeploy/restart the API. CORS is not authorization; Sanctum bearer tokens and Laravel middleware/policies remain authoritative.

## 6. Online Smoke Tests

1. Visit the Vercel site and verify GoRouter paths reload directly, including `/login`, `/register`, and an authenticated route.
2. Sign in with the initial admin account created through `php artisan admin:create`, then register a separate test account. Confirm public registration assigns the `student` role regardless of submitted client data.
3. Confirm student read access to announcements/events/schedule and personal notifications/profile. Confirm student requests to `/api/v1/students`, staff writes, and admin user-management endpoints receive `403`.
4. Sign in as staff and create/edit/delete one announcement and event. Confirm another staff account cannot update or delete those records by direct API request.
5. Sign in as administrator and verify student CRUD, user role management, global schedule and notification management, and management of all announcements/events.
6. Check browser DevTools Network: API requests must use HTTPS and never include database credentials. Check Render logs for database/CORS errors without printing secret values.

## Local Verification

From the project root:

```powershell
php artisan test
php artisan route:list --path=api/v1
php -l app/Console/Commands/ImportSqliteToPostgres.php
```

From `flutter_app`:

```powershell
flutter analyze
flutter test
flutter build web --release --dart-define="API_BASE_URL=https://<your-render-service>.onrender.com/api"
```

The automated test suite uses in-memory SQLite. A live PostgreSQL integration check requires a separate empty test database and must not point at production data.