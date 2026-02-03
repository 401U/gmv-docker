# GMV Docker 构建与部署指南

## 项目介绍

GMV (GB28181 Media Video) 是一个基于 Rust 语言开发的 GB28181 视频监控系统，包含以下核心组件：

- **session 信令服务**：设备管理、状态监控、告警处理等
- **stream 流媒体服务**：视频流处理、格式转换、录制等
- 支持 TCP/UDP 端口复用、单机/集群部署
- 提供 HTTP-FLV、MP4 等输出格式

## 目录结构

```
.
├── config/                  # 配置文件目录
│   ├── session_config.yml   # 信令服务配置模板
│   └── stream_config.yml    # 流媒体服务配置模板
├── gmv-src/                 # GMV 项目源码（Git Submodule）
├── gmv-vision/              # GMV 前端示例（Git Submodule）
├── Dockerfile               # 完整服务 Dockerfile
├── Dockerfile.session       # 仅信令服务 Dockerfile
├── Dockerfile.stream        # 仅流媒体服务 Dockerfile
├── Dockerfile.frontend      # 前端服务 Dockerfile
├── docker-compose.yml       # 完整服务 docker-compose 配置
├── docker-compose.session.yml # 仅信令服务 docker-compose 配置
├── docker-compose.stream.yml  # 仅流媒体服务 docker-compose 配置
└── .github/                 # GitHub Action 工作流
    └── workflows/
        └── docker-build.yml # Docker 构建工作流
```

## 构建指南

### 1. 克隆仓库

```bash
git clone https://github.com/your-username/gmv-docker.git
cd gmv-docker
```

### 2. 更新子模块

```bash
git submodule update --init --recursive
```

### 3. 构建项目（本地）

使用提供的构建脚本在本地构建项目：

```bash
# 赋予脚本执行权限
chmod +x build.sh

# 运行构建脚本
./build.sh
```

构建脚本会：
1. 安装必要的系统依赖
2. 构建和安装 FFmpeg 6.1
3. 构建 session 和 stream 服务
4. 将构建产物复制到 `build` 目录

### 4. 构建 Docker 镜像

在本地构建完成后，可以构建 Docker 镜像：

```bash
# 构建完整服务镜像
docker build -t ghcr.io/401U/gmv:latest .

# 构建仅信令服务镜像
docker build -t ghcr.io/401U/gmv-session:latest -f Dockerfile.session .

# 构建仅流媒体服务镜像
docker build -t ghcr.io/401U/gmv-stream:latest -f Dockerfile.stream .

# 构建前端服务镜像
docker build -t ghcr.io/401U/gmv-frontend:latest -f Dockerfile.frontend .
```

#### 构建仅信令服务镜像

```bash
docker build -t ghcr.io/401U/gmv-session:latest -f Dockerfile.session .
```

#### 3. 构建仅流媒体服务镜像

```bash
docker build -t ghcr.io/401U/gmv-stream:latest -f Dockerfile.stream .
```

### 4. 构建前端服务镜像

```bash
docker build -t ghcr.io/401U/gmv-frontend:latest -f Dockerfile.frontend .
```

## Docker Compose 部署指南

### 1. 运行完整服务（包含数据库、session、stream 和前端）

```bash
# 设置环境变量（可选）
export WAN_IP=your-public-ip

# 启动服务
docker-compose up -d

# 查看服务状态
docker-compose ps

# 停止服务
docker-compose down
```

### 2. 运行仅信令服务（包含数据库和 session）

```bash
docker-compose -f docker-compose.session.yml up -d
```

### 3. 运行仅流媒体服务

```bash
# 设置信令服务地址（可选）
export HOOK_URI=http://your-session-server:18567/session/hook

docker-compose -f docker-compose.stream.yml up -d
```

## 部署指南

### 1. 运行完整服务

```bash
docker run -d \
  --name gmv \
  -p 5060:5060/tcp \
  -p 5060:5060/udp \
  -p 8080:18567/tcp \
  -p 8554:18570/tcp \
  -v ./config:/app/config \
  -v ./logs:/app/logs \
  -v ./videos:/app/videos \
  -v ./pics:/app/pics \
  -e DB_HOST=your-db-host \
  -e DB_PORT=3306 \
  -e DB_NAME=gmv \
  -e DB_USER=your-db-user \
  -e DB_PASS=your-db-pass \
  -e LAN_IP=your-lan-ip \
  -e WAN_IP=your-wan-ip \
  ghcr.io/401U/gmv:latest
```

### 2. 运行仅信令服务

```bash
docker run -d \
  --name gmv-session \
  -p 5060:5060/tcp \
  -p 5060:5060/udp \
  -p 8080:18567/tcp \
  -v ./config:/app/config \
  -v ./logs:/app/logs \
  -v ./videos:/app/videos \
  -v ./pics:/app/pics \
  -e DB_HOST=your-db-host \
  -e DB_PORT=3306 \
  -e DB_NAME=gmv \
  -e DB_USER=your-db-user \
  -e DB_PASS=your-db-pass \
  -e LAN_IP=your-lan-ip \
  -e WAN_IP=your-wan-ip \
  ghcr.io/401U/gmv-session:latest
```

### 3. 运行仅流媒体服务

```bash
docker run -d \
  --name gmv-stream \
  -p 8554:18570/tcp \
  -v ./config:/app/config \
  -v ./logs:/app/logs \
  -v ./videos:/app/videos \
  -e HOOK_URI=http://your-session-server:18567/session/hook \
  -e PROXY_ADDR=http://your-proxy-addr \
  ghcr.io/401U/gmv-stream:latest
```

## 环境变量配置

### 信令服务环境变量

| 环境变量 | 描述 | 默认值 |
| -------- | ---- | ------ |
| `DB_HOST` | MySQL 数据库主机 | `127.0.0.1` |
| `DB_PORT` | MySQL 数据库端口 | `3306` |
| `DB_NAME` | MySQL 数据库名称 | `gmv` |
| `DB_USER` | MySQL 数据库用户 | `gmv` |
| `DB_PASS` | MySQL 数据库密码 | `password` |
| `LAN_IP` | 局域网 IP 地址 | `127.0.0.1` |
| `WAN_IP` | 公网 IP 地址 | `127.0.0.1` |
| `SIP_PORT` | SIP 协议端口 | `5060` |
| `SIP_DOMAIN` | SIP 域 | `5101000000` |
| `SIP_DOMAIN_ID` | SIP 域 ID | `51010000002000000001` |
| `HTTP_SOURCE` | HTTP 接口根路径 | `http://127.0.0.1:18567` |
| `ALARM_ENABLE` | 是否开启告警推送 | `false` |
| `ALARM_PUSH_URL` | 告警推送地址 | `http://127.0.0.1:38888/event/alarm` |
| `ALARM_PRIORITY` | 告警等级 | `4` |
| `VIDEO_STORAGE` | 视频存储路径 | `./videos/down` |
| `PICS_ENABLE` | 是否开启采集拍照 | `false` |
| `PICS_PUSH_URL` | 图片推送地址 | `http://127.0.0.1:18567/session/edge/upload/picture` |
| `PICS_CRON` | 拍照周期（Cron 表达式） | `0 */5 * * * *` |
| `PICS_NUM` | 连拍张数 | `1` |
| `PICS_INTERVAL` | 连拍间隔（秒） | `1` |
| `PICS_STORAGE` | 图片存储路径 | `./pics/raw` |
| `PICS_FORMAT` | 图片存储格式 | `jpeg` |
| `STREAM_S1_PUB_IP` | 流媒体服务 S1 公网 IP | `127.0.0.1` |
| `STREAM_S1_PUB_PORT` | 流媒体服务 S1 公网端口 | `18568` |
| `STREAM_S1_LOCAL_IP` | 流媒体服务 S1 局域网 IP | `127.0.0.1` |
| `STREAM_S1_LOCAL_PORT` | 流媒体服务 S1 局域网端口 | `18570` |

### 流媒体服务环境变量

| 环境变量 | 描述 | 默认值 |
| -------- | ---- | ------ |
| `HOOK_URI` | 信令服务地址 | `http://127.0.0.1:18567/session/hook` |
| `PROXY_ADDR` | 流代理地址 | `http://127.0.0.1` |

## GitHub Action 构建

本项目配置了 GitHub Action 工作流，用于自动构建和推送 Docker 镜像到 GitHub Container Registry。

### 触发条件

- 代码推送（push）到 main/master 分支
- 标签发布（tag）
- 手动触发

### 构建产物

- `ghcr.io/401U/gmv`: 完整服务镜像
- `ghcr.io/401U/gmv-session`: 仅信令服务镜像
- `ghcr.io/401U/gmv-stream`: 仅流媒体服务镜像

### 多架构支持

- `linux/amd64`
- `linux/arm64`

## 配置文件说明

配置文件位于 `config/` 目录下：

- `session_config.yml`: 信令服务配置模板
- `stream_config.yml`: 流媒体服务配置模板

这些配置文件使用 YAML 格式，支持通过环境变量覆盖配置项。

## 前端示例说明

### 1. 前端项目介绍

`gmv-vision` 是 GMV 项目的前端展示示例，使用 Vue 框架开发，提供了设备管理、视频播放、云台控制等功能。

### 2. 前端服务访问

使用 Docker Compose 部署时，前端服务默认运行在 `http://localhost:80`，可以通过浏览器访问。

### 3. 前端配置

前端服务的配置通过环境变量设置：

| 环境变量 | 描述 | 默认值 |
| -------- | ---- | ------ |
| `API_BASE_URL` | 后端 API 地址 | `http://127.0.0.1:18567` |

可以在 `docker-compose.yml` 文件中修改这些环境变量。

## 注意事项

1. **数据库初始化**：首次部署时，需要初始化数据库。数据库初始化脚本位于 `gmv-src/session/assets/` 目录下。

2. **网络配置**：
   - `LAN_IP` 必须设置为容器所在网络的实际 IP 地址，不能使用 `127.0.0.1`
   - `WAN_IP` 应设置为可从外部访问的公网 IP 地址

3. **存储配置**：
   - 建议使用持久化卷挂载视频和图片存储目录
   - 多节点部署时，应使用 NFS 等共享文件系统

4. **安全配置**：
   - 生产环境中应修改默认的数据库密码
   - 应配置适当的防火墙规则，限制访问

5. **性能优化**：
   - 对于高并发场景，建议使用集群部署
   - 可根据实际需求调整 Docker 容器的资源限制

## 参考链接

- [GMV 项目源码](https://github.com/epimore/gmv)
- [GB28181 协议标准](https://www.itu.int/rec/T-REC-H.264)
- [Docker 官方文档](https://docs.docker.com/)


