#!/bin/bash

# 构建脚本，参考 gmv-src/.github/workflows/rust.yml

set -e

echo "开始构建 GMV 项目..."

# 创建构建目录
mkdir -p build

# 进入 gmv-src 目录
cd gmv-src

echo "安装依赖..."
# 注意：这里需要根据不同的操作系统调整安装命令
# 对于 Ubuntu/Debian
if [ -f /etc/debian_version ]; then
    sudo apt update
    sudo apt install -y nasm pkg-config
# 对于 CentOS/RHEL
elif [ -f /etc/redhat-release ]; then
    sudo yum install -y nasm pkg-config
# 对于 Alpine
elif [ -f /etc/alpine-release ]; then
    sudo apk add --no-cache nasm pkgconf
fi

echo "构建和安装 FFmpeg 6.1..."
# 克隆 FFmpeg 仓库
git clone --depth=1 https://github.com/FFmpeg/FFmpeg -b release/6.1

# 构建和安装 FFmpeg
cd FFmpeg
./configure --enable-shared --prefix=/usr/local
make -j$(nproc)
sudo make install
sudo ldconfig
cd ..

# 设置 PKG_CONFIG_PATH
export PKG_CONFIG_PATH=/usr/local/lib/pkgconfig

echo "构建 Rust 项目..."
# 构建 session 服务
cd session
cargo build --release
# 复制构建产物到 build 目录
cp target/release/gmv-session ../..//build/
cd ..

# 构建 stream 服务
cd stream
cargo build --release
# 复制构建产物到 build 目录
cp target/release/gmv-stream ../..//build/
cd ..

cd ..

echo "构建完成！构建产物已复制到 build 目录。"
echo "可以使用以下命令构建 Docker 镜像："
echo "  docker build -t ghcr.io/401U/gmv:latest ."
echo "  docker build -t ghcr.io/401U/gmv-session:latest -f Dockerfile.session ."
echo "  docker build -t ghcr.io/401U/gmv-stream:latest -f Dockerfile.stream ."
