# Docker 部署指南

本项目支持使用 Docker 进行开发环境和生产环境的部署。

## 快速开始

### 使用 Docker Compose（推荐）

#### 1. 开发环境

```bash
# 启动开发环境（支持热更新）
docker-compose --profile dev up

# 后台运行
docker-compose --profile dev up -d

# 查看日志
docker-compose --profile dev logs -f

# 停止服务
docker-compose --profile dev down
```

开发环境特点：

- 端口：`9999`
- 支持热更新（HMR）
- Mock 数据默认可用
- 源代码挂载，修改即时生效

#### 2. 生产环境（Nginx）

```bash
# 构建并启动生产环境
docker-compose --profile prod up -d

# 停止服务
docker-compose --profile prod down
```

生产环境特点：

- 端口：`80`
- 使用 Nginx 提供静态文件服务
- 开启 Gzip 压缩
- 配置静态资源缓存

#### 3. 生产环境（带 Mock）

```bash
# 构建并启动带 Mock 的生产环境
docker-compose --profile prod-mock up -d

# 停止服务
docker-compose --profile prod-mock down
```

适用场景：

- 演示环境
- 后端接口未就绪时的临时部署
- 测试环境

### 使用 Docker 命令

#### 开发环境

```bash
# 构建开发镜像
docker build --target development -t vue3-vant4-mobile:dev .

# 运行开发容器
docker run -d \
  -p 9999:9999 \
  -v $(pwd):/app \
  -v /app/node_modules \
  -e VITE_USE_MOCK=true \
  --name vue3-vant4-mobile-dev \
  vue3-vant4-mobile:dev
```

#### 生产环境

```bash
# 构建生产镜像
docker build --target production -t vue3-vant4-mobile:prod .

# 运行生产容器
docker run -d \
  -p 80:80 \
  --name vue3-vant4-mobile-prod \
  vue3-vant4-mobile:prod
```

#### 生产环境（带 Mock）

```bash
# 构建带 Mock 的生产镜像
docker build --target production-with-mock -t vue3-vant4-mobile:prod-mock .

# 运行带 Mock 的生产容器
docker run -d \
  -p 4173:4173 \
  -e VITE_USE_MOCK=true \
  -e VITE_GLOB_PROD_MOCK=true \
  --name vue3-vant4-mobile-prod-mock \
  vue3-vant4-mobile:prod-mock
```

## 镜像说明

### 多阶段构建

本项目使用多阶段构建优化镜像大小：

1. **deps 阶段**：安装依赖
2. **builder 阶段**：构建应用
3. **production 阶段**：使用 Nginx 提供静态文件（推荐用于生产）
4. **production-with-mock 阶段**：使用 Node.js 运行预览服务，支持 Mock（适用于演示环境）
5. **development 阶段**：开发环境，支持热更新

### 镜像大小对比

| 阶段                 | 镜像大小 | 说明                |
| -------------------- | -------- | ------------------- |
| development          | ~500MB   | 包含完整开发环境    |
| production           | ~50MB    | 仅 Nginx + 静态文件 |
| production-with-mock | ~500MB   | 包含 Node.js 运行时 |

## Mock 数据配置

### 开发环境

开发环境默认启用 Mock，无需额外配置。

### 生产环境（带 Mock）

在 `docker-compose.yml` 中设置环境变量：

```yaml
environment:
  - VITE_USE_MOCK=true
  - VITE_GLOB_PROD_MOCK=true
```

或在 Dockerfile 中：

```dockerfile
ENV VITE_USE_MOCK=true
ENV VITE_GLOB_PROD_MOCK=true
```

### 自定义 Mock 数据

Mock 文件位于 `mock/` 目录，修改后会自动生效（开发环境）。

## 环境变量

### 开发环境

| 变量名                | 默认值        | 说明                              |
| --------------------- | ------------- | --------------------------------- |
| `NODE_ENV`            | `development` | 环境模式                          |
| `VITE_USE_MOCK`       | `true`        | 是否启用 Mock                     |
| `VITE_PORT`           | `9999`        | 开发服务器端口                    |
| `CHOKIDAR_USEPOLLING` | `true`        | 文件监听模式（Docker 中推荐开启） |

### 生产环境

| 变量名                | 默认值       | 说明                  |
| --------------------- | ------------ | --------------------- |
| `NODE_ENV`            | `production` | 环境模式              |
| `VITE_GLOB_PROD_MOCK` | `true`       | 生产环境是否启用 Mock |

## 常见问题

### 1. 热更新不生效

确保 `CHOKIDAR_USEPOLLING` 和 `WATCHPACK_POLLING` 设置为 `true`：

```yaml
environment:
  - CHOKIDAR_USEPOLLING=true
  - WATCHPACK_POLLING=true
```

### 2. 跨容器访问 API

如果需要在 Docker 容器中访问宿主机的 API，使用 `host.docker.internal`：

```env
VITE_PROXY=[["/api","http://host.docker.internal:8001"]]
```

### 3. 端口冲突

修改 `docker-compose.yml` 中的端口映射：

```yaml
ports:
  - '自定义端口:容器端口'
```

### 4. 构建缓存问题

如果依赖更新后构建异常，清除缓存重新构建：

```bash
docker-compose --profile dev build --no-cache
docker-compose --profile dev up
```

## 部署到云服务器

### 使用 Docker Compose

1. 上传项目文件到服务器
2. 安装 Docker 和 Docker Compose
3. 运行：

```bash
docker-compose --profile prod up -d
```

### 使用纯 Docker

```bash
# 构建镜像
docker build --target production -t vue3-vant4-mobile:latest .

# 运行容器
docker run -d -p 80:80 --name vue3-vant4-mobile --restart always vue3-vant4-mobile:latest
```

## 更多资源

- [Vite Docker 部署指南](https://vitejs.dev/guide/static-deploy.html)
- [Docker 官方文档](https://docs.docker.com/)
- [Docker Compose 官方文档](https://docs.docker.com/compose/)
