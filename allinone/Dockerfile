FROM debian:12-slim

ENV DEBIAN_FRONTEND=noninteractive
ENV TZ=Asia/Shanghai

# Install tini
RUN apt-get update && apt-get install -y tini && rm -rf /var/lib/apt/lists/*

# Install basic packages and dependencies
RUN apt-get update && apt-get install -y \
    sudo \
    wget \
    curl \
    gnupg2 \
    lsb-release \
    ca-certificates \
    apt-transport-https \
    software-properties-common \
    supervisor \
    && rm -rf /var/lib/apt/lists/*

# Add PHP 8.4 repository
RUN curl -sSLo /tmp/php.gpg https://packages.sury.org/php/apt.gpg \
    && gpg --dearmor < /tmp/php.gpg > /usr/share/keyrings/php-archive-keyring.gpg \
    && echo "deb [signed-by=/usr/share/keyrings/php-archive-keyring.gpg] https://packages.sury.org/php/ bookworm main" > /etc/apt/sources.list.d/php.list

# Install all services: Nginx, PHP 8.4, MariaDB, and Redis
RUN apt-get update && apt-get install -y \
    nginx \
    php8.4-bcmath \
    php8.4-bz2 \
    php8.4-cli \
    php8.4-common \
    php8.4-curl \
    php8.4-fpm \
    php8.4-gd \
    php8.4-gmp \
    php8.4-igbinary \
    php8.4-intl \
    php8.4-mbstring \
    php8.4-mysql \
    php8.4-opcache \
    php8.4-readline \
    php8.4-redis \
    php8.4-soap \
    php8.4-xml \
    php8.4-yaml \
    php8.4-zip \
    mariadb-server \
    mariadb-client \
    redis-server \
    git \
    unzip \
    cron \
    && rm -rf /var/lib/apt/lists/*

# Install Composer
RUN curl -sS https://getcomposer.org/installer | php -- --install-dir=/usr/local/bin --filename=composer

# Configure timezone
RUN ln -sf /usr/share/zoneinfo/$TZ /etc/localtime && echo $TZ > /etc/timezone

# Configure PHP 8.4
RUN sed -i "s|;date.timezone =|date.timezone = ${TZ}|" /etc/php/8.4/fpm/php.ini \
    && sed -i "s|;date.timezone =|date.timezone = ${TZ}|" /etc/php/8.4/cli/php.ini \
    && sed -i 's/upload_max_filesize = 2M/upload_max_filesize = 50M/' /etc/php/8.4/fpm/php.ini \
    && sed -i 's/post_max_size = 8M/post_max_size = 50M/' /etc/php/8.4/fpm/php.ini \
    && sed -i 's/max_execution_time = 30/max_execution_time = 300/' /etc/php/8.4/fpm/php.ini \
    && sed -i 's/memory_limit = 128M/memory_limit = 512M/' /etc/php/8.4/fpm/php.ini

# Configure Nginx
RUN rm -f /etc/nginx/sites-enabled/default
COPY nginx.conf /etc/nginx/sites-available/sspanel.conf
RUN ln -s /etc/nginx/sites-available/sspanel.conf /etc/nginx/sites-enabled/

# Configure Redis
RUN sed -i 's/# maxmemory <bytes>/maxmemory 256mb/' /etc/redis/redis.conf \
    && sed -i 's/# maxmemory-policy noeviction/maxmemory-policy allkeys-lru/' /etc/redis/redis.conf

# Configure MariaDB
RUN mkdir -p /var/run/mysqld \
    && chown mysql:mysql /var/run/mysqld \
    && chmod 755 /var/run/mysqld

# Create application directory
WORKDIR /var/www/sspanel

# Clone SSPanel-UIM repository
RUN git clone --depth=1 -b master https://github.com/Anankke/SSPanel-UIM.git . \
    && composer install --no-dev --optimize-autoloader

# Set permissions
RUN chown -R www-data:www-data /var/www/sspanel \
    && chmod -R 755 /var/www/sspanel \
    && chmod -R 777 /var/www/sspanel/storage \
    && chmod -R 777 /var/www/sspanel/config

COPY entry.sh /entry.sh
# Configure supervisor for all services
COPY supervisord.conf /etc/supervisor/conf.d/supervisord.conf

# Setup cron
COPY crontab /var/spool/cron/crontabs/www-data
RUN chown www-data:crontab /var/spool/cron/crontabs/www-data \
    && chmod 600 /var/spool/cron/crontabs/www-data

# Create data directories and set permissions
RUN mkdir -p /var/lib/mysql /var/log/mysql /var/lib/redis \
    && chown mysql:mysql /var/lib/mysql /var/log/mysql \
    && chown redis:redis /var/lib/redis

# Expose port
EXPOSE 80

# Health check
HEALTHCHECK --interval=30s --timeout=10s --start-period=90s --retries=3 \
    CMD curl -f http://localhost/ || exit 1

# Use tini as init system
ENTRYPOINT ["/usr/bin/tini", "--", "/entry.sh"]
#"/usr/bin/supervisord", "-c", "/etc/supervisor/conf.d/supervisord.conf"
