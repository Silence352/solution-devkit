#!/bin/bash
# 中国站 Docker + Compose 单机应用安装(黄金样例,派生自官方 dify-ollama 形态并按 skill 规则修订)
# 用法: install-app.sh <EIP地址>
#   EIP 仅在应用需要感知自己的对外地址(生成回调/外链/分享 URL)时传入;无此需求的服务(纯后端、
#   中间件、数据库类)删除本参数,不要机械保留
set -euo pipefail

APP_NAME="myapp"
APP_IMAGE="swr.cn-north-4.myhuaweicloud.com/hw-sac/${APP_NAME}:1.0.0"
ACCELERATOR="https://b4a1f63a156e435f9aeb797bdf515250.mirror.swr.myhuaweicloud.com"
LOGFILE="/var/log/${APP_NAME}-install.log"

log() { echo "[$(date -Is)] [${APP_NAME}] $*"; }

exec 1>"$LOGFILE" 2>&1

log "开始安装 ${APP_NAME}"

# 1. 预检查
if [ "$(id -u)" -ne 0 ]; then echo "需要 root 权限运行" >&2; exit 1; fi
[ -n "${1:-}" ] || { echo "用法: $0 <EIP地址>" >&2; exit 1; }
EIP="$1"
command -v lsb_release >/dev/null || apt-get update -y && apt-get install -y lsb_release
AVAILABLE_GB=$(df -BG / | awk 'NR==2 {print $4}' | tr -dc '0-9')
[ "$AVAILABLE_GB" -ge 40 ] || { log "磁盘空间不足: 需要 40GB, 当前 ${AVAILABLE_GB}GB"; exit 1; }
log "预检查通过: root=${EIP} 架构=$(uname -m) 磁盘=${AVAILABLE_GB}GB"

# 2. 安装 Docker(华为云源,幂等)
if ! command -v docker >/dev/null; then
    log "安装 Docker(华为云开源镜像站)"
    apt-get update -y
    apt-get install -y ca-certificates curl software-properties-common
    install -m 0755 -d /etc/apt/keyrings
    curl -fsSL https://mirrors.huaweicloud.com/docker-ce/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
    echo "deb [arch=amd64 signed-by=/etc/apt/keyrings/docker.asc] https://mirrors.huaweicloud.com/docker-ce/linux/ubuntu $(lsb_release -cs) stable" > /etc/apt/sources.list.d/docker-ce.list
    apt-get update -y
    apt-get install -y docker-ce docker-compose-plugin
else
    log "Docker 已安装: $(docker --version)"
fi

# 3. 配置 SWR 镜像加速器(合并写入 daemon.json;清理无 scheme 前缀的非法条目避免历史坏值驻留)
mkdir -p /etc/docker
python3 - "$ACCELERATOR" <<'PY'
import json, re, sys
path, acc = "/etc/docker/daemon.json", sys.argv[1]
try:
    cfg = json.load(open(path))
except Exception:
    cfg = {}
mirrors = [m for m in cfg.get("registry-mirrors", []) if re.match(r"^https?://", m)]
if acc not in mirrors:
    mirrors.append(acc)
cfg["registry-mirrors"] = mirrors
json.dump(cfg, open(path, "w"))
PY
systemctl daemon-reload
systemctl reset-failed docker.service || true
systemctl enable --now docker
systemctl restart docker
log "Docker 加速器已配置并重启"

# 4. 拉取镜像(SWR 区域仓直拉,有限重试)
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

# 5. 写入 Compose 配置(临时文件替换,避免半成品)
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

# 6. 启动并等待真实健康检查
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
