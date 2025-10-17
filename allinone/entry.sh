#!/bin/bash

echo "Starting all-in-one SSPanel initialization..."

# Initialize MySQL data directory if it doesn't exist
if [ ! -d "/var/lib/mysql/mysql" ]; then
    echo "Initializing MySQL data directory..."
    mysql_install_db --user=mysql --datadir=/var/lib/mysql
fi

# Start MySQL temporarily to setup database
echo "Starting MySQL for initialization..."
mysqld_safe --user=mysql --skip-networking --socket=/tmp/mysql_init.sock &
MYSQL_PID=$!

# Wait for MySQL to start
echo "Waiting for MySQL to start..."
while [ ! -S /tmp/mysql_init.sock ]; do
    sleep 1
done

# Create database and user
echo "Setting up database and user..."
mysql --socket=/tmp/mysql_init.sock -e "
    CREATE DATABASE IF NOT EXISTS sspanel CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
    CREATE USER IF NOT EXISTS 'www-data'@'localhost' IDENTIFIED VIA unix_socket;
    GRANT ALL PRIVILEGES ON sspanel.* TO 'www-data'@'localhost';
    FLUSH PRIVILEGES;
"

# Stop temporary MySQL
echo "Stopping temporary MySQL..."
mysqladmin --socket=/tmp/mysql_init.sock shutdown

# Wait for MySQL to stop
echo "Waiting for MySQL to stop..."
while [ -S /tmp/mysql_init.sock ]; do
    sleep 1
done

echo "MySQL stopped successfully."

echo "Starting all services with supervisord..."

# Start all services with supervisord
/usr/bin/supervisord -c /etc/supervisor/conf.d/supervisord.conf &
SUPERVISORD_PID=$!

# Wait for services to start
echo "Waiting for services to start..."
while true; do
    not_running=$(supervisorctl status | grep -v RUNNING | wc -l)
    if [ "$not_running" -eq 0 ]; then
        echo "✅ All services are running"
        break
    else
        echo "⏳ Waiting for services to start..."
        sleep 2
    fi
done

cd /var/www/sspanel
# Initialize SSPanel database if tables don't exist
if ! mysql sspanel -e "SHOW TABLES" 2>/dev/null | grep -q user; then
    echo "Initializing SSPanel database..."
    
    sudo -u www-data php xcat Migration new
    sudo -u www-data php xcat Migration latest
    sudo -u www-data php xcat Tool importSetting
    
    echo "Creating admin user..."
    echo -e "$SSP_ADMIN\n$SSP_ADMIN_PASS\ny\n" | sudo -u www-data php xcat Tool createAdmin || echo "Admin user creation failed or already exists"
    echo "SSPanel database initialization completed."
else
    echo "Migrating SSPanel database..."
    sudo -u www-data php xcat Migration latest
    sudo -u www-data php xcat Tool importSetting
    echo "SSPanel database migration completed."
fi

# Fix permissions after initialization
echo "Fixing file permissions..."
chown -R www-data:www-data /var/www/sspanel
chmod 755 /var/www/sspanel/storage
chmod 755 /var/www/sspanel/config

echo "All-in-one initialization completed!"

# Wait for supervisord to complete
wait $SUPERVISORD_PID
