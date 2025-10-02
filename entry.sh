#!/bin/bash

echo "Starting distributed SSPanel initialization..."

# docker-compose healthcheck ensures MySQL and Redis are ready

# Start all services with supervisord
echo "Starting all services with supervisord..."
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

echo "Initializing SSPanel database..."

# 尝试运行 Migration new，如果数据库为空会成功
# 如果数据库不为空，会失败并继续执行 latest
sudo -u www-data php xcat Migration new 2>/dev/null || \
    sudo -u www-data php xcat Migration latest

# 导入设置
sudo -u www-data php xcat Tool importSetting

# 创建管理员（如果配置了）
if [ -n "$SSP_ADMIN" ]; then
    echo "Creating admin user..."
    echo -e "$SSP_ADMIN\n$SSP_ADMIN_PASS\ny\n" | sudo -u www-data php xcat Tool createAdmin || echo "Admin user creation failed or already exists"
fi

echo "SSPanel database initialization completed."

# Fix permissions after initialization
echo "Fixing file permissions..."
chown -R www-data:www-data /var/www/sspanel
chmod 755 /var/www/sspanel/storage
chmod 755 /var/www/sspanel/config

echo "Distributed SSPanel initialization completed!"

# Wait for supervisord to complete
wait $SUPERVISORD_PID

