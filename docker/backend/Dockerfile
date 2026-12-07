FROM php:8.4-cli-alpine

RUN apk add --no-cache \
    bash \
    curl \
    libpng-dev \
    libjpeg-turbo-dev \
    freetype-dev \
    libzip-dev \
    oniguruma-dev \
    && docker-php-ext-configure gd --with-freetype --with-jpeg \
    && docker-php-ext-install pdo pdo_mysql mbstring zip pcntl bcmath gd

# Izinkan unggah foto profil hingga 8 MB (selaras validasi Laravel max:5120 KB)
RUN printf "upload_max_filesize=8M\npost_max_size=10M\nmemory_limit=256M\n" \
    > /usr/local/etc/php/conf.d/smartwardrobe.ini

COPY --from=composer:2 /usr/bin/composer /usr/bin/composer

WORKDIR /var/www/html

COPY smartcabinet-api/ /var/www/html/
COPY docker/backend/entrypoint.sh /usr/local/bin/entrypoint.sh

# Bersihkan CRLF Windows bila di-upload langsung dari laptop Windows ke VPS Linux
RUN sed -i 's/\r$//' /usr/local/bin/entrypoint.sh \
    && chmod +x /usr/local/bin/entrypoint.sh \
    && rm -f bootstrap/cache/*.php .env \
    && composer install --no-dev --optimize-autoloader --no-interaction \
    && mkdir -p storage/app/public/avatars storage/framework/cache storage/framework/sessions storage/framework/views storage/logs bootstrap/cache \
    && chmod -R 775 storage bootstrap/cache

EXPOSE 8000

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
