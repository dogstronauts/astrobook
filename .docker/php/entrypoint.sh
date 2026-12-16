#!/bin/sh

set -e

#first arg is `-f` or `--some-option`
if [ "${1#-}" != "$1" ]; then
  set -- php-fpm "$@"
fi

application_environment="${APP_ENV:-}"
if [ -z "$application_environment" ] && [ -f .env.local.php ]; then
    application_environment="$(php -r '$variables = require ".env.local.php"; echo $variables["APP_ENV"] ?? "";')"
fi
application_environment="${application_environment:-dev}"

if [ "$1" = 'php-fpm' ] || [ "$1" = 'php' ] || [ "$1" = 'bin/console' ]; then
           if [ "$application_environment" = 'prod' ]; then
               composer install --prefer-dist --no-interaction --no-dev --optimize-autoloader
#               bin/console importmap:install
#               bin/console tailwind:build --minify
#               bin/console asset-map:compile
           else
                composer install --prefer-dist --no-interaction
                bin/console doctrine:migrations:migrate --no-interaction --allow-no-migration
                bin/console lexik:jwt:generate-keypair --skip-if-exists
           fi

fi

exec "$@"
