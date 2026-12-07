#!/usr/bin/env bash
set -e

cd /var/www/html

if [ ! -f .env ]; then
    cp .env.example .env
fi

if ! grep -q "^APP_KEY=base64:" .env; then
    php artisan key:generate --force
fi

mkdir -p storage/app/public/avatars storage/framework/cache storage/framework/sessions storage/framework/views storage/logs bootstrap/cache

echo "[Node 1] Menjalankan migrasi database MySQL ..."
php artisan migrate --force

# Jalankan worker pencatat MQTT di background bila diaktifkan
if [ "${MQTT_ENABLED}" = "true" ]; then
    echo "[Node 1] Menjalankan worker php artisan mqtt:subscribe ..."
    php artisan mqtt:subscribe &
fi

echo "[Node 1] Menjalankan Smart Wardrobe Web & API Server di 0.0.0.0:8000 ..."
cd /var/www/html/public
exec php -S 0.0.0.0:8000 ../vendor/laravel/framework/src/Illuminate/Foundation/resources/server.php
