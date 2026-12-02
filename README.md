# Utakeep
Utakeep is a Laravel application for tracking and sharing your karaoke repertoire.

You can organize songs by status, follow other users, and browse karaoke activity in a timeline. Song search is powered by the iTunes Search API.
![Utakeep screenshot](docs/screenshot.png)

## Tech Stack
- PHP 8.2+
- Laravel 12
- Laravel Fortify
- Livewire 3
- MySQL
- Tailwind CSS 4
- Vite
- Laravel Sail

## Setup
### Laravel Sail
Use Ubuntu (including Ubuntu on WSL2), Bash, Git, Docker with a running Linux
daemon, and Docker Compose v2. Your user must be able to run Docker without
`sudo`. **Host PHP, Composer, Node.js, npm, and MySQL are not required.**
On WSL2, enable Docker Desktop integration and clone inside the Linux filesystem
for better performance. An internet connection and free service ports are needed.

```bash
git clone https://github.com/shiyuetc/utakeep.git
cd utakeep
bash scripts/setup.sh
```

Open http://localhost and register an account. Compiled assets are ready; a Vite
development server is not needed to view the app. This is a local development
setup, not a production deployment procedure.

The script:

1. Copies `.env.example` only when `.env` does not exist.
2. Installs `composer.lock` dependencies, including Sail, in an official Composer
   container pinned by its multi-platform digest (Composer 2.11.3 / PHP 8.5.13).
   No platform requirements are ignored. The proposed
   `laravelsail/php85-composer:latest` could not be fetched during verification;
   it is not used. See the [official Composer image](https://hub.docker.com/_/composer).
3. Builds and starts the existing PHP 8.5 Sail / MySQL 8.4 services, runs Composer
   scripts in Sail, and checks the actual runtime's platform requirements.
4. Generates an APP_KEY only if the loaded key is empty. An existing nonempty key
   and other `.env` settings are preserved. A configuration cache is cleared so
   the current `.env` is used.
5. Waits for a successful query using the application's DB credentials (up to
   60 attempts, with a 3-second connection timeout and 2-second retry delay),
   then runs pending migrations. It never runs `migrate:fresh`, resets the DB,
   or deletes volumes.
6. Runs `npm ci` and `npm run build` inside Sail using `package-lock.json`.

No seeder is required for normal operation. The existing `DatabaseSeeder` creates
a demo user with a known password and is not safe to run repeatedly, so setup
does not run it automatically. Use the registration page for your own account.

### Running setup again and daily development

Run `bash scripts/setup.sh` again after an interrupted setup or dependency change.
It keeps existing configuration, keys, and DB data, installs locked dependencies,
and applies only pending migrations. As with any schema change, back up valuable
data before applying new migrations. Do not run concurrent setup processes.

Use Sail for everyday commands:

```bash
./vendor/bin/sail up -d
./vendor/bin/sail npm run dev   # optional: frontend hot reload
./vendor/bin/sail artisan test
./vendor/bin/sail down         # retains the DB volume; do not add -v
```

Default ports: app `80`, Vite `5173`, MySQL `3306`, phpMyAdmin `8080`,
Mailpit SMTP `1025`, and Mailpit UI `8025`. If ports are occupied, copy
`.env.example` to `.env` before the first setup and set `APP_PORT`, `VITE_PORT`,
`FORWARD_DB_PORT`, `FORWARD_PHPMYADMIN_PORT`, `FORWARD_MAILPIT_PORT`, and/or
`FORWARD_MAILPIT_DASHBOARD_PORT`. Update `APP_URL` to match the chosen app port.
Never copy `.env.example` over an existing `.env`.

For an independent checkout on the same Docker host, use a distinct
`COMPOSE_PROJECT_NAME` and ports consistently for setup and subsequent Sail
commands. Changing the project name of an existing installation selects a
different DB volume; keep its original name to retain access to its data.

If setup fails, fix the reported cause and rerun it. For DB readiness failures,
check `docker compose logs mysql` and your existing DB settings without deleting
the volume. Changing DB credentials in `.env` does not change credentials already
stored in a MySQL volume. Do not publish `.env` or logs containing credentials.

The lockfiles and bootstrap digest pin dependencies, but Sail's OS packages and
the existing service image tags may change upstream. This is not a bit-for-bit
reproducible or universally OS/CPU-independent environment.
