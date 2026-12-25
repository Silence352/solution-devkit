# 宝塔面板快速部署(中国站)

## 目标站点与区域
- 站点:中国站;Region:cn-north-4(方案页部署入口已确认)

## 已核实的区域事实
- 公共镜像:CentOS 7.6 64bit(cn-north-4 可用)
- 规格:x1.2u.4g(Flexus X 实例)在售

## 资源与网络
- 新建 VPC 与子网(网段 192.168.0.0/16)
- 新建安全组,入方向放行 22/tcp(登录)与 8888/tcp(宝塔面板,公网访问)
- 1 台 ECS(系统盘 40 GB SAS)+ 1 个 EIP
- 计费参数:按月包周期(prePaid,默认 1 个月)

## 应用部署入口
- 面板安装脚本由发布平台管理,正式版地址用平台占位符,测试版用 {{userdata_url}}
- 脚本参数:EIP 地址

## 输出
- 说明部署后通过 http://<EIP>:8888 访问面板

## 交付文件
- 正式版:rapid-deployment-of-baota-panel.tf
- 测试版:rapid-deployment-of-baota-panel-test.tf
