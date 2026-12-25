# SQLBot 智能数据洞察单机部署(国际站)

## 目标站点与区域
- 站点:国际站;Region:me-east-1(方案页部署入口已确认)
- RFS Provider 1.73.1 已核实可用

## 已核实的区域事实
- 公共镜像:Ubuntu 22.04 server 64bit(me-east-1 可用,按名称 + public 查询,most_recent)
- 规格:x1.8u.16g(Flexus X 实例)在售;ECS 规格允许用户按部署指南调整
- EIP 带宽按流量计费,1-300 Mbit/s,默认 300

## 资源与网络
- 新建 VPC(192.168.0.0/16)与子网(网关 192.168.0.1)
- 新建安全组,入方向规则:
  | 端口 | 协议 | 来源 | 用途 |
  |---|---|---|---|
  | 80、443 | tcp | VPC 网段内 | 应用入口代理 |
  | 22 | tcp | VPC 网段内 | Cloud Shell 登录 |
  | 8000 | tcp | VPC 网段内 | SQLBot 应用端口 |
  | 8001 | tcp | VPC 网段内 | MCP 服务端口 |
  | 全部 | icmp | 0.0.0.0/0 | ping 连通性测试 |
- 1 台 ECS(Flexus,系统盘 100 GB SAS)+ 1 个 EIP 绑定
- 计费参数:默认 postPaid,可选 prePaid(月/年,周期 1-9/1-3)
- ECS 标签:app = _sac_sqlbot

## 应用部署入口
- 安装脚本 install_sqlbot.sh 由发布平台管理。正式版模板中安装脚本地址使用平台占位符;测试版使用 {{userdata_url}} 标记,验证时注入私有 OBS 预签名链接
- 脚本参数:EIP 地址(配置应用外部访问地址)

## 输出
- 说明类输出:部署完成后通过 http://<EIP>:8000 访问

## 交付文件
- 正式版:sqlbot-en.tf
- 测试版:sqlbot-en-test.tf
