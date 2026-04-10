# ============================================
# 阶段 1: 依赖安装
# ============================================
FROM node:22-alpine AS deps

# 安装 pnpm
RUN corepack enable && corepack prepare pnpm@9.8.0 --activate

WORKDIR /app

# 先复制依赖相关文件，利用 Docker 缓存层
COPY package.json pnpm-lock.yaml ./

# 安装依赖
RUN pnpm install --frozen-lockfile

# ============================================
# 阶段 2: 构建应用
# ============================================
FROM node:22-alpine AS builder

# 安装 pnpm
RUN corepack enable && corepack prepare pnpm@9.8.0 --activate

WORKDIR /app

# 复制依赖
COPY --from=deps /app/node_modules ./node_modules

# 复制项目文件
COPY . .

# 构建应用
RUN pnpm build

# ============================================
# 阶段 3: 生产环境运行 (带 Mock)
# ============================================
FROM node:22-alpine AS production-with-mock

# 安装 pnpm
RUN corepack enable && corepack prepare pnpm@9.8.0 --activate

WORKDIR /app

# 设置环境变量
ENV NODE_ENV=production
ENV VITE_USE_MOCK=true
ENV VITE_GLOB_PROD_MOCK=true

# 复制依赖
COPY --from=deps /app/node_modules ./node_modules

# 复制构建产物
COPY --from=builder /app/dist ./dist

# 复制必要文件
COPY package.json vite.config.ts ./
COPY build ./build
COPY mock ./mock
COPY types ./types
COPY .env .env.production ./

# 暴露端口
EXPOSE 4173

# 启动预览服务（包含 Mock）
CMD ["pnpm", "preview", "--", "--host", "0.0.0.0", "--port", "4173"]

# ============================================
# 阶段 4: 生产环境运行 (纯静态文件，使用 Nginx)
# ============================================
FROM nginx:alpine AS production

# 复制构建产物到 Nginx 目录
COPY --from=builder /app/dist /usr/share/nginx/html

# 复制 Nginx 配置
COPY nginx.conf /etc/nginx/conf.d/default.conf

# 暴露端口
EXPOSE 80

# 启动 Nginx
CMD ["nginx", "-g", "daemon off;"]

# ============================================
# 阶段 5: 开发环境
# ============================================
FROM node:22-alpine AS development

# 安装 pnpm
RUN corepack enable && corepack prepare pnpm@9.8.0 --activate

WORKDIR /app

# 设置环境变量
ENV NODE_ENV=development
ENV VITE_USE_MOCK=true
ENV CHOKIDAR_USEPOLLING=true
ENV WATCHPACK_POLLING=true

# 暴露端口
EXPOSE 9999

# 启动开发服务器
CMD ["sh", "-c", "pnpm install && pnpm dev"]
