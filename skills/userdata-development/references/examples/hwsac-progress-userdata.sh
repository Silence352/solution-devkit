#!/bin/bash
# HWSAC 部署进度包装器:Terraform user_data 内联引导契约样例(黄金样例)
# 本文件是 Terraform user_data 字段的内容(非 userdata/ 独立脚本),
# 派生自官方 ragflow 方案形态。平台 start.sh 由发布平台托管,不自写。
# 安装脚本地址在实际交付中使用占位符:正式版 {{application_install.sh}},测试版 {{userdata_url}}。
#
# 重要契约(见 regional-sources.md"平台行为契约"):
# - 安装脚本由 start.sh 内的 server.py 下载并执行(HWSAC_SCRIPT_FILE/HWSAC_SCRIPT_ARGS 自动传递),
#   本引导中【不要】再自行 wget+bash 安装脚本,否则双重执行
# - 部署成功后 5 分钟 server.py 自动关停 3030,"端口消失"是设计行为不是故障
# - 进度接口为 SSE GET /api/progress;排障先核对该路径与安全组 3030 入方向
set -euo pipefail

# 1. 预创建日志文件,避免进度服务启动时文件不存在(必须与安装脚本内 LOGFILE 一致)
touch /var/log/app-install.log

# 2. 进度服务依赖(解压 log_server.zip 需要 unzip,运行 server.py 需要 python3)
apt-get update -y >/dev/null 2>&1 || true
apt-get install -y unzip python3 >/dev/null 2>&1 || true

# 3. HWSAC 环境变量:安装脚本地址、传参、日志文件、日志行数、服务访问地址
export HWSAC_SCRIPT_FILE="{{application_install.sh}}"
export HWSAC_SCRIPT_ARGS=""
export HWSAC_LOG_FILE="/var/log/app-install.log"
export HWSAC_LOG_LINES="300"
# 进度页面向用户展示的服务入口;应用无需感知外部地址时也可用 ECS 内网地址
export HWSAC_SERVICE_URL="http://<EIP>"

# 4. 下载并运行平台 start.sh(进度服务监听 3030)
wget --tries=5 -T 15 -P /home/ "https://documentation-samples.obs.cn-north-4.myhuaweicloud.com/solution-as-code-publicbucket/solution-as-code-moudle/deploy-status/start.sh"
bash /home/start.sh
rm -rf /home/start.sh
