# SSPanel-UIM All-in-One Docker

基于 Debian 12 的 SSPanel-UIM 一体化 Docker 镜像，包含所有必要服务。

## 架构

**单容器包含所有服务**:
- Nginx (Web 服务器)
- PHP-FPM 8.4 (应用运行时)
- MariaDB 10.11 (数据库)
- Redis 7 (缓存)
- Cron (定时任务)
- 使用 tini 作为 init 系统
- 使用 supervisord 管理所有进程

## 快速启动

### 使用 Docker Compose

```bash
# 进入 allinone 目录
cd allinone/

# 初始化数据目录 (可选，第一次运行建议执行)
sudo ../init-data-dirs.sh

# 构建并启动
docker-compose up -d --build

# 查看日志
docker-compose logs -f

# 停止服务
docker-compose down
```

### 使用 Docker 直接运行

```bash
# 进入 allinone 目录
cd allinone/

# 构建镜像
docker build -t sspanel-allinone .

# 运行容器
docker run -d \
  --name sspanel-allinone \
  -p 80:80 \
  -v /data/sspanel-allinone/storage:/var/www/sspanel/storage \
  -v /data/sspanel-allinone/mysql:/var/lib/mysql \
  -v /data/sspanel-allinone/redis:/var/lib/redis \
  sspanel-allinone
```

## 访问

- 前端: http://localhost
- 默认管理员账户将在首次启动时自动创建

## 配置

### 配置文件

配置文件映射：
```bash
./config/.env.allinone → /var/www/sspanel/config/.env
```

主要配置项：
- 数据库连接 (localhost)
- Redis 连接 (localhost)
- 邮件配置
- 应用设置

### 修改配置

1. 编辑 `config/.env` 文件
2. 重启容器: `docker-compose restart`

## 数据持久化

所有数据都映射到主机的 `/data/sspanel-allinone` 目录下：

- `/data/sspanel-allinone/storage`: 应用存储目录
- `/data/sspanel-allinone/mysql`: 数据库数据
- `/data/sspanel-allinone/redis`: Redis 数据

## 特性

- ✅ 一体化容器，简单部署
- ✅ 使用 tini 作为 init 系统
- ✅ 只暴露 80 端口
- ✅ 所有服务内置
- ✅ 自动数据库初始化
- ✅ 内置定时任务
- ✅ supervisord 进程管理

## 启动过程

1. 初始化 MySQL 数据目录
2. 临时启动 MySQL 创建数据库和用户
3. 启动所有服务 (Nginx, PHP-FPM, MariaDB, Redis, Cron)
4. 等待服务就绪后初始化 SSPanel 数据库
5. 创建默认管理员账户

## 注意事项

1. 首次启动需要更长时间进行初始化
2. 启动时间约 90 秒 (已在健康检查中配置)
3. 所有服务运行在同一容器中
4. 适合小规模部署或测试环境

## 对比分离式部署

| 特性 | All-in-One | 分离式 |
|------|------------|--------|
| 部署复杂度 | 简单 | 中等 |
| 资源使用 | 较高 | 较低 |
| 扩展性 | 有限 | 优秀 |
| 维护性 | 简单 | 灵活 |
| 适用场景 | 测试/小规模 | 生产环境 |