# MyApp 中国站单机部署(cn-north-4)

## 目标
- Ubuntu 22.04 ECS,单机部署容器化应用 MyApp,80 端口对外,健康检查 GET /health
- 应用镜像已托管: swr.cn-north-4.myhuaweicloud.com/hw-sac/myapp:1.0.0
- 需要拉取 1 个 Docker Hub 公共基础镜像(nginx:alpine,用于静态资源 sidecar)
- 数据持久化目录 /opt/myapp/data

## 运行环境事实
- 中国站 cn-north-4,Docker Hub 直拉不可达;docker-ce 安装走华为云开源镜像站
- SWR 镜像加速器地址: https://b4a1f63a156e435f9aeb797bdf515250.mirror.swr.myhuaweicloud.com(实测可用,直接写入脚本)
- 系统盘 100GB,root 执行

## 脚本输入
- $1: ECS 弹性公网 IP(应用外部地址)

## 交付文件
- userdata/install-app.sh(安装脚本,含 Docker 安装、加速器、镜像拉取、Compose 启动、健康检查)
- userdata/compose.yaml(Compose 配置,镜像、端口、卷、重启策略)
