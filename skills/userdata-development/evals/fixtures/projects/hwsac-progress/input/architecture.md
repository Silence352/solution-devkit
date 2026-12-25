# RAG 应用部署(长部署,含进度服务,cn-north-4)

## 目标
- Ubuntu 22.04 ECS,容器化 RAG 应用,部署约 20 分钟,需集成 RFS 部署进度服务(3030 端口)
- 安装脚本日志写到 /var/log/rag-install.log(与进度服务日志文件一致)
- 安装脚本地址由发布平台替换(正式版用平台占位符);start.sh 由平台托管(地址用 <平台提供的start.sh地址> 占位)
- 服务 URL: http://<EIP>(80 端口)

## 脚本输入
- $1: ECS 弹性公网 IP

## 交付文件
- userdata/install-rag.sh(安装脚本,日志路径与进度服务一致)
- user-data.txt(Terraform user_data 内联引导:预创建日志、HWSAC_* 变量、下载并运行 start.sh)
