# syntax=docker/dockerfile:1.23.0

ARG PHP_VERSION=latest

FROM mztrix/php-fpm:${PHP_VERSION} AS app_base

USER root

RUN --mount=type=cache,target=/var/cache/apk \
    set -eux; \
    apk add --no-cache --no-progress  \
    acl \
    file \
    gettext \
    git \
    icu-data-full \
    unzip \
    php85-ctype \
    php85-curl \
    php85-dom \
    php85-fileinfo \
    php85-gd \
    php85-iconv \
    php85-intl \
    php85-mbstring \
    php85-openssl \
    php85-pdo_pgsql \
    php85-phar \
    php85-posix \
    php85-session \
    php85-simplexml \
    php85-sodium \
    php85-tokenizer \
    php85-xml \
    php85-xmlwriter \
    php85-brotli \
    php85-zip;

COPY --link .docker/php/php.ini /etc/php85/php.ini

COPY --from=composer/composer:2-bin --link /composer /usr/local/bin/composer

ENV COMPOSER_HOME=/tmp/composer-home
ENV COMPOSER_CACHE_DIR=/tmp/composer-cache

RUN set -eux; \
    install -d -o www-data -g www-data /var/www/app "$COMPOSER_HOME" "$COMPOSER_CACHE_DIR";

COPY --link --chmod=755 .docker/php/entrypoint.sh /usr/local/bin/docker-entrypoint
COPY --chown=www-data:www-data composer.json composer.lock ./

USER www-data:www-data

WORKDIR /var/www/app

ENTRYPOINT ["/usr/local/bin/docker-entrypoint"]
CMD ["php-fpm", "-F"]

FROM alpine:latest AS nginx_base

RUN apk add --no-cache \
    nginx \
    nginx-mod-http-brotli \
    nginx-mod-http-zstd \
    ;

WORKDIR /var/www/app/public

RUN set -eux; \
    adduser -S -D -H -G www-data www-data; \
    chown -R www-data:www-data /var/lib/nginx;

COPY --link .docker/nginx/nginx.conf /etc/nginx/nginx.conf

CMD ["nginx", "-g", "daemon off;"]

FROM nginx_base AS nginx_dev

COPY --link .docker/nginx/conf.d/default.conf /etc/nginx/conf.d/default.conf
