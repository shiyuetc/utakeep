#!/usr/bin/env bash
set -Eeuo pipefail
trap 'printf "Setup failed at line %s. Fix the error and rerun bash scripts/setup.sh.\n" "$LINENO" >&2' ERR

cd "$(dirname "${BASH_SOURCE[0]}")/.."
command -v docker >/dev/null || { echo 'Docker is required.' >&2; exit 1; }
docker info >/dev/null
docker compose version >/dev/null

# Official Composer 2.11.3 with PHP 8.5.13; pin the multi-platform index.
bootstrap_image='composer:2@sha256:5b2137f112f939a92788ceb5e55f54859d9dbf467a44037cf7760bdda949f365'
export WWWUSER="${WWWUSER:-$(id -u)}"
export WWWGROUP="${WWWGROUP:-$(id -g)}"

if [[ ! -e .env ]]; then
    (umask 077; cp .env.example .env)
fi

# Install the locked dependencies (including Sail) without host PHP or bypassing
# platform checks. Scripts run later inside the actual Sail runtime.
docker run --rm --user "$(id -u):$(id -g)" \
    --env COMPOSER_HOME=/tmp/composer \
    --volume "$PWD:/app" --workdir /app "$bootstrap_image" \
    composer install --no-interaction --prefer-dist --no-scripts

docker compose up -d --build
app() { docker compose exec -T --user "$WWWUSER" laravel.test "$@"; }
app php artisan config:clear
app composer install --no-interaction --prefer-dist
app composer check-platform-reqs

# Laravel/Dotenv parses the key; never print it or replace an existing key.
# shellcheck disable=SC2016
app php -r '
require "vendor/autoload.php";
$app = require "bootstrap/app.php";
$kernel = $app->make(Illuminate\Contracts\Console\Kernel::class);
$kernel->bootstrap();
exit(empty(config("app.key")) ? $kernel->call("key:generate", ["--no-interaction" => true]) : 0);
'

# Check the application's real DB credentials, not merely mysqladmin ping.
# Each connection attempt has a timeout; credentials/errors are not printed.
# shellcheck disable=SC2016
app php -r '
require "vendor/autoload.php";
$app = require "bootstrap/app.php";
$app->make(Illuminate\Contracts\Console\Kernel::class)->bootstrap();
$connection = config("database.default");
config(["database.connections.$connection.options.".PDO::ATTR_TIMEOUT => 3]);
for ($attempt = 0; $attempt < 60; $attempt++) {
    try {
        Illuminate\Support\Facades\DB::connection()->select("SELECT 1");
        exit(0);
    } catch (Throwable $e) {
        Illuminate\Support\Facades\DB::purge();
        sleep(2);
    }
}
fwrite(STDERR, "Database not ready. Check DB settings and docker compose logs mysql.\n");
exit(1);
'
app php artisan migrate --no-interaction
# No automatic seeding: the existing seeder inserts a non-idempotent demo user.
app npm ci
app npm run build
echo 'Setup complete. Open APP_URL (default: http://localhost).'
