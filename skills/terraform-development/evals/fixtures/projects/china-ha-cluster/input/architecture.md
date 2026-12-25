# 高可用 RabbitMQ 集群(中国站)

## 目标站点与区域
- 站点:中国站;Region:cn-north-4

## 已核实的区域事实
- 公共镜像:CentOS 7.6 64bit
- 规格:s6.medium.2 在售

## 资源与网络
- 新建 VPC 与子网
- 新建安全组,入方向放行:22/tcp(登录)、5672/tcp(AMQP)、15672/tcp(管理控制台)、25672/tcp 与 4369/tcp(集群内部端口);集群内部端口来源为 VPC 网段
- 3 台 ECS 组成 RabbitMQ 集群(系统盘 40 GB + 数据盘 100 GB),每台绑定 1 个 EIP(共 3 个)
- 计费参数:默认 postPaid
- 集群管理员账号 admin,密码用户输入

## 应用部署入口
- 每个节点的安装脚本由发布平台管理,正式版地址用平台占位符,测试版用 {{userdata_url}}
- 脚本需要:节点 EIP/主机信息、管理员用户名与密码

## 输出
- 三个节点的管理控制台访问地址(http://<各节点EIP>:15672)
- 验证说明

## 交付文件
- 正式版:build-a-highly-available-RabbitMQ-cluster.tf
- 测试版:build-a-highly-available-RabbitMQ-cluster-test.tf
