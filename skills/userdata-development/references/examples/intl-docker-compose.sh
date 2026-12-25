#!/bin/bash
# 国际站 Docker + Compose 单机应用安装(黄金样例)
# 用法: install-app.sh <EIP地址>
#   EIP 仅在应用需要感知自己的对外地址时传入;无此需求的服务删除本参数
set -euo pipefail

APP_NAME="myapp"
APP_IMAGE="swr.ap-southeast-1.myhuaweicloud.com/hw-sac/${APP_NAME}:1.0.0"
LOGFILE="/var/log/${APP_NAME}-install.log"

log() { echo "[$(date -Is)] [${APP_NAME}] $*"; }

exec 1>"$LOGFILE" 2>&1

log "开始安装 ${APP_NAME}"

# 1. 预检查
if [ "$(id -u)" -ne 0 ]; then echo "需要 root 权限运行" >&2; exit 1; fi
[ -n "${1:-}" ] || { echo "用法: $0 <EIP地址>" >&2; exit 1; }
EIP="$1"
AVAILABLE_GB=$(df -BG / | awk 'NR==2 {print $4}' | tr -dc '0-9')
[ "$AVAILABLE_GB" -ge 40 ] || { log "磁盘空间不足: 需要 40GB, 当前 ${AVAILABLE_GB}GB"; exit 1; }
log "预检查通过: EIP=${EIP} 架构=$(uname -m) 磁盘=${AVAILABLE_GB}GB"

# 2. 安装 Docker(国际站,幂等)
if ! command -v docker >/dev/null; then
    log "安装 Docker(get.docker.com)"
    curl -fsSL --retry 5 --connect-timeout 15 https://get.docker.com -o /tmp/get-docker.sh
    sh /tmp/get-docker.sh
    rm -f /tmp/get-docker.sh
else
    log "Docker 已安装: $(docker --version)"
fi
systemctl enable --now docker

# 3. 拉取镜像(SWR 区域仓直拉,有限重试;无托管镜像时可直接拉 Docker Hub)
pull_with_retry() {
    local image="$1" tries=0
    until docker pull "$image"; do
        tries=$((tries + 1))
        [ "$tries" -ge 5 ] && { log "拉取镜像失败: $image"; exit 1; }
        log "重试拉取 ${image}(${tries}/5)"; sleep 3
    done
}
pull_with_retry "$APP_IMAGE"
log "镜像拉取完成: ${APP_IMAGE}"

# 4. 写入 Compose 配置(临时文件替换)
install -d /opt/${APP_NAME}
cat > /opt/${APP_NAME}/compose.yaml.tmp <<YAML
services:
  ${APP_NAME}:
    image: ${APP_IMAGE}
    container_name: ${APP_NAME}
    restart: always
    ports:
      - "80:80"
    volumes:
      - /opt/${APP_NAME}/data:/var/lib/${APP_NAME}
    environment:
      APP_PUBLIC_URL: "http://${EIP}"
YAML
mv /opt/${APP_NAME}/compose.yaml.tmp /opt/${APP_NAME}/compose.yaml

# 5. 启动并等待真实健康检查
docker compose -f /opt/${APP_NAME}/compose.yaml up -d
log "等待服务就绪"
tries=0
until curl -fsS --connect-timeout 5 "http://127.0.0.1:80/health" >/dev/null 2>&1; do
    tries=$((tries + 1))
    [ "$tries" -ge 30 ] && { log "健康检查超时: 容器状态 $(docker ps --filter name=${APP_NAME} --format '{{.Status}}')"; exit 1; }
    sleep 3
done

log "安装完成,访问地址: http://${EIP}"
echo "安装完成,访问地址: http://${EIP}"
