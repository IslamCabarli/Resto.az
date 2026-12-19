FROM php:8.4-cli-bookworm

# Project-scoped development runtime; no PHP installation on the Windows host.
RUN apt-get update \
    && apt-get install -y --no-install-recommends git unzip libpq-dev \
    && docker-php-ext-install -j"$(nproc)" pdo_pgsql pgsql \
    && rm -rf /var/lib/apt/lists/*

# Laravel Reverb's CLI server requires POSIX signal handling.
RUN docker-php-ext-install pcntl

COPY --from=composer:2.11.3 /usr/bin/composer /usr/local/bin/composer

RUN groupadd --gid 1000 resto \
    && useradd --uid 1000 --gid resto --create-home resto \
    && install -d -o resto -g resto /home/resto/.cache/composer

ENV COMPOSER_CACHE_DIR=/home/resto/.cache/composer
WORKDIR /app
USER resto

# Install dependencies and start artisan serve explicitly; see the root README.
CMD ["sleep", "infinity"]
