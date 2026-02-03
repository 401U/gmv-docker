# 运行阶段
FROM alpine:3.18 AS runner

# 安装运行时依赖
RUN apk add --no-cache \
    ffmpeg \
    openssl \
    ca-certificates \
    tzdata

# 创建非 root 用户
RUN addgroup -S gmv && adduser -S gmv -G gmv

# 设置工作目录
WORKDIR /app

# 从容器外拷贝构建产物（假设构建产物在 ./build 目录下）
COPY ./build/gmv-session /app/
COPY ./build/gmv-stream /app/

# 复制配置文件和资源
COPY ./gmv-src/session/assets /app/session/assets
COPY ./gmv-src/stream/assets /app/stream/assets

# 创建配置目录
RUN mkdir -p /app/config

# 复制配置文件模板
COPY config/session_config.yml /app/config/
COPY config/stream_config.yml /app/config/

# 设置权限
RUN chown -R gmv:gmv /app

# 切换到非 root 用户
USER gmv

# 暴露端口
EXPOSE 5060/tcp 5060/udp 8080/tcp 8554/tcp

# 设置环境变量
ENV TZ=Asia/Shanghai

# 启动命令
CMD ["sh", "-c", "cd /app && ./gmv-session start -c /app/config/session_config.yml & ./gmv-stream start -c /app/config/stream_config.yml"]
