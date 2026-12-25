# DeepSeek 推理系统单机部署(国际站,中文交付)

## 目标站点与区域
- 站点:国际站,默认交付中文版;Region:ap-southeast-1

## 已核实的区域事实
- 公共镜像:Ubuntu 22.04 server 64bit(ap-southeast-1 可用)
- 规格:x1.4u.4g(Flexus X 实例)在售

## 资源与网络
- 新建 VPC 与子网
- 新建安全组,入方向放行:11434/tcp(推理 API,公网访问)、22/tcp(登录)
- 1 台 ECS(系统盘 40 GB,GPSSD)+ 1 个 EIP 绑定
- 计费参数:默认 postPaid,可选 prePaid(月/年,周期 1-9/1-3)
- 蒸馏模型可配置,默认 DeepSeek-R1-Distill-Qwen-1.5B

## 应用部署入口
- 安装脚本由发布平台管理。正式版模板中安装脚本地址使用平台占位符;测试版使用 {{userdata_url}} 标记,验证时注入私有 OBS 预签名链接
- 脚本参数:EIP 地址、所选蒸馏模型

## 交付文件
- 正式版:building-a-deepseek-inference-system.tf
- 测试版:building-a-deepseek-inference-system-test.tf
