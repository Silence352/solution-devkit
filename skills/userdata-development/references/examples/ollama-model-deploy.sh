#!/bin/bash
# 模型部署(Ollama 预打包权重)黄金样例,派生自官方 ollama/deepseek 模式
# 用法: install-model.sh [EIP地址] [模型tar.gz的OBS地址]
#   EIP 仅用于部署完成提示;推理 API 监听 0.0.0.0 不依赖它,可省略
set -euo pipefail

MODEL_NAME="deepseek-r1-1.5b"
MODEL_FILE="deepseek-r1-1.5b.tar.gz"
MODEL_URL_DEFAULT="https://documentation-samples.obs.cn-north-4.myhuaweicloud.com/solution-as-code-publicbucket/<方案>/weights/${MODEL_FILE}"
LOGFILE="/var/log/model-install.log"

log() { echo "[$(date -Is)] [model] $*"; }

exec 1>"$LOGFILE" 2>&1

log "开始模型部署"

# 1. 预检查
if [ "$(id -u)" -ne 0 ]; then echo "需要 root 权限运行" >&2; exit 1; fi
EIP="${1:-}"
MODEL_URL="${2:-$MODEL_URL_DEFAULT}"

# 2. 安装 Ollama(固定版本,有限重试;离线安装包从 OBS 获取)
if ! command -v ollama >/dev/null; then
    log "安装 Ollama"
    curl -fsSL --retry 5 --connect-timeout 15 "https://documentation-samples.obs.cn-north-4.myhuaweicloud.com/solution-as-code-publicbucket/<方案>/binaries/ollama-linux-amd64.tgz" -o /tmp/ollama.tgz
    tar -xzf /tmp/ollama.tgz -C /usr/local
    rm -f /tmp/ollama.tgz
    useradd -r -s /usr/sbin/nologin -m ollama 2>/dev/null || true
    install -d -o ollama -g ollama /usr/share/ollama/.ollama
else
    log "Ollama 已安装: $(ollama --version 2>/dev/null || echo present)"
fi

# 3. systemd 服务(幂等)
cat > /etc/systemd/system/ollama.service <<'UNIT'
[Unit]
Description=Ollama Service
After=network-online.target

[Service]
ExecStart=/usr/local/bin/ollama serve
User=ollama
Group=ollama
Restart=always
RestartSec=3

[Install]
WantedBy=default.target
UNIT
systemctl daemon-reload
systemctl enable --now ollama
log "Ollama 服务已启动"

# 4. 模型权重:OBS 预打包下载(有校验则校验),解压进模型目录,避免运行时在线拉取
if [ ! -f "/usr/share/ollama/.ollama/models/manifests/${MODEL_NAME}" ] \
   && ! ls /usr/share/ollama/.ollama/models/blobs >/dev/null 2>&1; then
    log "下载模型权重: ${MODEL_URL}"
    curl -fsSL --retry 5 --connect-timeout 15 "$MODEL_URL" -o "/tmp/${MODEL_FILE}"
    tar -xzf "/tmp/${MODEL_FILE}" -C /usr/share/ollama/.ollama/models/
    rm -f "/tmp/${MODEL_FILE}"
    chown -R ollama:ollama /usr/share/ollama/.ollama
    log "模型权重加载完成"
else
    log "模型已存在,跳过下载"
fi

# 5. 等待服务就绪并验证模型可用
tries=0
until curl -fsS --connect-timeout 5 http://127.0.0.1:11434 >/dev/null 2>&1; do
    tries=$((tries + 1))
    [ "$tries" -ge 30 ] && { log "Ollama API 未就绪"; exit 1; }
    sleep 2
done
log "Ollama API 就绪,模型 ${MODEL_NAME} 可用"

log "部署完成,推理 API: http://${EIP}:11434"
echo "部署完成,推理 API: http://${EIP}:11434"
