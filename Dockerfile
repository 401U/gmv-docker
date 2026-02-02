# 构建阶段
FROM alpine:3.18 AS builder

# 安装必要的系统依赖
RUN apk add --no-cache \
    build-base \
    clang \
    llvm \
    pkgconf \
    ffmpeg-dev \
    openssl-dev \
    musl-dev \
    git \
    curl \
    tar \
    gzip

# 手动安装最新版本的 Rust
RUN curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y

# 配置环境变量
ENV PATH="/root/.cargo/bin:$PATH"
ENV CARGO_REGISTRIES_CRATES_IO_PROTOCOL=sparse

# 设置工作目录
WORKDIR /app

# 复制子模块中的代码
COPY gmv-src/ /app/

# 构建 session 服务
WORKDIR /app/session
RUN cargo build --release

# 构建 stream 服务
WORKDIR /app/stream
RUN cargo build --release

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

# 从构建阶段复制构建产物
COPY --from=builder /app/session/target/release/gmv-session /app/
COPY --from=builder /app/stream/target/release/gmv-stream /app/

# 复制配置文件和资源
COPY --from=builder /app/session/assets /app/session/assets
COPY --from=builder /app/stream/assets /app/stream/assets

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
