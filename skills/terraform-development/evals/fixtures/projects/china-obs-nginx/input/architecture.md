# 通过 Nginx 访问 OBS(中国站)

## 目标站点与区域
- 站点:中国站;Region:cn-north-4

## 已核实的区域事实
- 公共镜像:CentOS 7.6 64bit
- 规格:x1.1u.2g 在售;带宽 5 Mbit/s

## 资源与网络
- 新建 VPC 与子网
- 新建安全组,入方向放行 80/tcp(公网访问)
- 1 台 ECS(系统盘 100 GB SAS)+ 1 个 EIP
- 计费参数:默认 postPaid
- Nginx 反向代理的目标 OBS 桶已由用户创建,桶名作为输入(默认空,用户部署时填写)

## 应用部署入口
- 安装脚本由发布平台管理,正式版用平台占位符,测试版用 {{userdata_url}}
- 脚本参数:EIP、OBS 桶名

## 输出
- 说明部署后通过 http://<EIP> 访问代理

## 交付文件
- 正式版:accessing-obs-through-nginx.tf
- 测试版:accessing-obs-through-nginx-test.tf
