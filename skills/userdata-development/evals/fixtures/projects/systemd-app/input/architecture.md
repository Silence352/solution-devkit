# Webhook 服务单机部署(cn-east-3,无容器)

## 目标
- Ubuntu 22.04 ECS,部署 Node.js 编写的 webhook 服务(webhook-svc)
- 发行包 OBS 托管: https://documentation-samples.obs.cn-east-3.myhuaweicloud.com/.../webhook-svc-1.2.0.tar.gz
- 服务监听 9000,健康检查 GET /healthz;数据目录 /opt/webhook-svc/data
- 以 systemd 服务常驻,开机自启

## 脚本输入
- $1: ECS 弹性公网 IP

## 交付文件
- userdata/install-app.sh
