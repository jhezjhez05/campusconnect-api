FROM debian:bookworm-slim AS flutter

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update -o Acquire::Retries=5 && apt-get install -y --no-install-recommends -o Dpkg::Use-Pty=0 \
        ca-certificates curl git unzip xz-utils libglu1-mesa \
    && git clone --depth 1 --branch 3.50.2 https://github.com/flutter/flutter.git /opt/flutter \
    && /opt/flutter/bin/flutter config --enable-web \
    && /opt/flutter/bin/flutter precache --web \
    && apt-get clean && rm -rf /var/lib/apt/lists/*

ENV PATH="/opt/flutter/bin:/opt/flutter/bin/cache/dart-sdk/bin:${PATH}"

WORKDIR /app/flutter_app
COPY flutter_app/pubspec.yaml flutter_app/pubspec.lock* ./
RUN flutter pub get
COPY flutter_app .
RUN flutter build web --release --dart-define="API_BASE_URL=/api"

FROM php:8.3-apache

ENV APACHE_DOCUMENT_ROOT=/var/www/html/public
ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update -o Acquire::Retries=5 -o Acquire::Check-Valid-Until=false && apt-get install -y --no-install-recommends -o Dpkg::Use-Pty=0 \
        libicu-dev libpq-dev libzip-dev unzip \
    && docker-php-ext-install -j"$(nproc)" bcmath intl mbstring pdo_pgsql zip \
    && a2enmod rewrite headers \
    && sed -ri 's/AllowOverride None/AllowOverride All/' /etc/apache2/apache2.conf \
    && sed -ri 's/Listen 80/Listen 10000/' /etc/apache2/ports.conf \
    && sed -ri 's/<VirtualHost \*:80>/<VirtualHost *:10000>/' /etc/apache2/sites-available/000-default.conf \
    && sed -ri "s!/var/www/html!${APACHE_DOCUMENT_ROOT}!g" /etc/apache2/sites-available/000-default.conf \
    && apt-get clean && rm -rf /var/lib/apt/lists/*

COPY --from=composer:2 /usr/bin/composer /usr/bin/composer

WORKDIR /var/www/html

COPY . .
COPY --from=flutter /app/flutter_app/build/web ./public

RUN composer install --no-dev --no-interaction --no-progress --prefer-dist --optimize-autoloader

RUN mkdir -p storage/framework/cache/data storage/framework/sessions \
        storage/framework/views storage/logs bootstrap/cache \
    && chown -R www-data:www-data storage bootstrap/cache

EXPOSE 10000

CMD ["apache2-foreground"]