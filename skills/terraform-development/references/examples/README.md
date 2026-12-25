# 黄金样例库

本目录是官方生产模板的派生样例库,覆盖单机、集群、无服务器、托管服务、容器、对象存储加速等全部高频场景。每个样例来自华为云官方生产模板,2026-12 快照,均通过 `scripts/check_template.py --formal` 零失败。写新模板时按下方索引找到最接近的样例作骨架,再按 [参数合同](../parameter-contracts.md) 与 [资源配方](../resource-recipes.md) 调整。

**形态**:全部样例已转写为 HCL `.tf`(发布管线 CI 要求,`.tf` 会被拒)。多行 user_data 用 heredoc,插值用 HCL 原生语法。

## 按样例查产品

| 样例文件 | 站点 | 场景 | 覆盖产品与数量 |
|---|---|---|---|
| `sqlbot-intl.tf` | 国际站 | 单机应用 | VPC、VPC 子网、安全组含 6 条规则、EIP、ECS;含完整参数合同、国际站 Provider 块 bss-intl、`_sac_` 标签 |
| `sqlbot.tf` | 中国站 | 单机应用 | 同上行;对照看站点差异:无 `bss` 端点、中文 description 与中文输出 `访问入口` |
| `rabbitmq.tf` | 中国站 | 多节点集群 | VPC、子网、安全组 6 条集群端口规则、EIP ×3 为 count 式、ECS ×3 内联数据盘;多节点独立 user_data、每节点访问输出 |
| `es.tf` | 中国站 | HA 集群角色分派 | VPC、子网、安全组、ECS 云服务器组反亲和、ECS ×3 按角色不同规格、EIP ×2 为 count 式且仅对外节点 |
| `mongodb-intl.tf` 中文版 | 国际站 | HA + 共享出口,国际站中文版 | VPC、子网、安全组、ECS ×3 主从角色带内联数据盘、EIP、NAT 网关、NAT SNAT 规则;中文 description 与中文输出 `验证MongoDB`。国际站默认交付中文版,本样例与下一行英文版构成双版对照,资源结构完全一致 |
| `mongodb-intl-en.tf` 英文版 | 国际站 | HA + 共享出口,国际站英文版 | 同上一行资源清单;英文 description 与英文输出 `Verifying_MongoDB`,英文版仅在用户明确要求时交付 |
| `waf-intl.tf` | 国际站 | 复用已有网络 | EIP、ECS;`subnet_id`/`security_group_id` 为用户输入,不建 VPC/子网/安全组;TLS 证书变量 sensitive |
| `serverless.tf` | 中国站 | 无服务器 | FunctionGraph 函数加触发器、SMN 主题、CES 告警规则 ×3;数据源:CSMS 凭据查询、已有 ECS 查询;凭据变量 sensitive |
| `magento-intl.tf` | 国际站 | 托管服务全家桶 | VPC、子网、安全组、EIP ×2 + EIP 绑定、ECS ×2、ECS 云服务器组、RDS ×2 + RDS 数据库、DCS Redis、CSS ×2、CBR、SFS Turbo、IAM 委托、ELB 经典型全链——负载均衡、监听器、后端组、成员 ×2、健康检查;数据源:DCS 规格查询、RDS 实例查询;含企业项目参数 |
| `cdn-intl.tf` | 国际站 | 对象存储 + 加速 | OBS + OBS 桶策略、CDN 域名、DNS Zone + 记录集;无计算资源 |
| `cce-app-intl.tf` | 国际站 | 容器集群 | VPC、子网、EIP、CCE 集群 + 节点池 + 插件 ×3;数据源:CCE 插件模板查询;节点池密码变量 sensitive |

## 按产品查样例

反向索引:

| 产品 | 样例 |
|---|---|
| VPC / 子网 / 安全组 | sqlbot 双版本、rabbitmq、elasticsearch、mongodb、magento |
| EIP | 除 serverless、cdn 外全部;count 式多 EIP见 rabbitmq、elasticsearch |
| ECS | sqlbot 双版本、rabbitmq、elasticsearch、mongodb、waf、magento |
| ECS 云服务器组反亲和 | elasticsearch、magento |
| ECS 内联数据盘 | rabbitmq、mongodb;独立 EVS 卷 + 挂载形态见 [资源配方](../resource-recipes.md) |
| NAT 网关 / SNAT | mongodb 双版 ap-southeast-3 中文、ap-southeast-1 英文 |
| RDS 及数据库 | magento |
| DCS Redis | magento |
| CSS 搜索集群 | magento |
| CBR 备份 / SFS Turbo / IAM 委托 | magento |
| ELB 经典型 loadbalancer/listener/pool/member/monitor | magento |
| OBS 及桶策略 / CDN / DNS | cdn |
| CCE 集群、节点池、插件 | cce |
| FunctionGraph / SMN / CES 告警 | serverless |
| CSMS 凭据数据源 | serverless |
| 镜像查询 / AZ 查询数据源 | 所有含 ECS 的样例 |

## 使用要点

- 样例中的 Provider `version` 是各官方模板当时的取值,1.42.0 ~ 1.73.1 不等;新交付按目标站点 RFS 版本表现状核实,不照抄。
- 国际站默认交付中文版,description 与输出用中文,华为云文档链接 `/intl/zh-cn/`;仅用户明确要求时才交付英文版,参考 mongodb 双版对照。中国站一律中文。
- 镜像名、规格、端口按方案与目标区域重新核实,不跨区域照搬。
- 测试版派生:复制正式版,仅改入方向来源为测试机 `/32`、安装脚本地址为 `{{userdata_url}}`,其余零差异;用 `scripts/check_template.py --pair` 核对。
- 整体复检:`python3 scripts/check_template.py references/examples/*.tf --formal`;HCL 交付跑 `terraform fmt -check -recursive` 后同样用该检查器(`.tf` 与 `.tf` 均支持)。
