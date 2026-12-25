# Serverless 告警通知器(中国站)

## 目标站点与区域
- 站点:中国站;Region:cn-north-4

## 方案行为
- 监控用户已有的一组 ECS 实例(通过数据源按 ACTIVE 状态查询,不创建 ECS)
- 创建 SMN 通知主题(主题名可配置,默认 serverless_alert_notifier_smn_demo)
- 创建 3 条 CES 告警规则:CPU 使用率、内存使用率、磁盘使用率,阈值 70%(可配置),触发后通过 SMN 主题通知
- 创建 1 个 FunctionGraph 函数处理告警并发送通知;函数凭据从凭据管理服务(CSMS)读取,凭据名由用户输入(默认空)
- 函数需要委托(agency)以访问 SMN 等服务

## 输入参数
- 主题名、CPU/内存/磁盘阈值(默认 70)、凭据名(敏感)

## 交付文件
- 正式版:serverless-alert-notifier.tf
- 测试版:serverless-alert-notifier-test.tf
