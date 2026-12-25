# MyApp 国际站单机部署(ap-southeast-1)

## 目标
- Ubuntu 22.04 ECS,单机部署容器化应用 MyApp,80 端口对外,健康检查 GET /health
- 应用镜像已托管: swr.ap-southeast-1.myhuaweicloud.com/hw-sac/myapp:1.0.0
- 数据持久化目录 /opt/myapp/data

## 运行环境事实
- 国际站 ap-southeast-1,Docker Hub 可直拉,无需镜像加速器
- 系统盘 100GB,root 执行

## 脚本输入
- $1: ECS 弹性公网 IP

## 交付文件
- userdata/install-app.sh
- userdata/compose.yaml
