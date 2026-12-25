# Terraform 模板开发方法

本方法从华为云 SAC 官方生产模板提炼。样例用于归纳结构和实现方式，具体资源参数、区域值和软件版本仍需按当前方案核实。

## 开发顺序

1. 从已确认的 `architecture.md` 列出资源、网络连接、输入参数、应用安装入口和输出。
2. 确定模板面向的站点和 Region。中国站与国际站分开核对镜像、服务可用性、软件源、OBS/SWR 地址和 Provider 支持情况。
3. 按 [Provider 版本与字段](#provider-版本与字段) 确定 RFS Provider 版本，并核对实际使用的资源和数据源。
4. 按统一结构编写正式版，再按双版本规则派生测试版。
5. 核对 Terraform 与 userdata、Compose、端口、安全组、输出和 README 之间的接口。
6. 格式化并进行可用的本地校验。

## 建议的文件结构

交付格式为 HCL `.tf`——发布管线 CI 的 directory-structure 规则要求每个站点目录至少含一个 `.tf`，terraform-policy 检查器不识别 `.tf.json`，JSON 形态会被 CI 拒绝。块依次为 `terraform`、`provider`、`variable`、`data`、`local` 如有、`resource`、`output`；HCL 原生表达式直接写，无需 `${...}` 包裹；JSON 表达式与转义规则见 [tfjson-conventions.md](tfjson-conventions.md)，用于核对平台侧已发布模板（历史生产归档中大量为 `.tf.json`，是发布管线转换后的产物）。按职责组织内容块，通常依次包含：

1. Terraform 和 Provider 声明
2. 用户变量及校验
3. 数据源和局部值
4. 网络与安全组
5. 公网访问资源
6. 计算和托管服务
7. `user_data` 或 userdata 模板引用
8. 输出

小型方案可以放在一个 `.tf` 文件中。区域或场景导致配置明显不同时，可以拆成独立文件，文件名应能看出站点、Region 或部署变体。

## 注释规则

HCL 模板的 `#` 注释仅用于必要的结构性说明（资源用途、双版本差异标记），不写冗余注释；user_data 内不写说明性注释，仅保留 `#!/bin/bash` 解释器声明。变量和输出的 `description` 应简洁，说明当前值的用途、必要单位和使用条件。资源用途、站点差异、双版本规则和实现依据写入 `architecture.md` 或交付说明。

## 站点和 Region

华为云 RFS 模板按目标 Region 交付时，在 Provider 中明确固定 Region，避免让单份模板看起来支持未验证的 Region。中国站和国际站分别核实镜像、服务可用性、下载地址和文档链接。

按目标读者选择模板语言:中国站交付内容使用中文;国际站区分中文版与英文版,默认交付中文版——description 与输出用中文,华为云文档链接使用 `/intl/zh-cn/` 路径——仅当用户明确要求英文交付时才使用英文和 `/intl/en-us/` 链接。两版资源与参数行为一致,站点表达和 endpoint 按目标模板调整。

## Provider 版本与字段

- RFS 交付模板在 `terraform.required_providers.huaweicloud` 中声明 `source = "huawei.com/provider/huaweicloud"`。按目标站点核实可用版本与停止服务 EOS 日期，使用官方推荐的 `>=` 或 `>` 显式约束，版本下限按实际使用的资源和字段确定。RFS 在约束范围内选择其支持的版本。正式版与测试版使用同一约束。[中国站 RFS 版本表](https://support.huaweicloud.com/productdesc-aos/rf_02_0006.html)、[国际站 RFS 版本表](https://support.huaweicloud.com/intl/zh-cn/productdesc-aos/rf_02_0006.html)
- Registry 的 `huaweicloud/huaweicloud` 文档用于核对公共 Provider 的参数和行为。两份 RFS 版本表均将 `1.72.1` 的 EOS 列为 2026 年 7 月 30 日，因此本 Skill 将它作为字段参考。新交付以目标 RFS 环境当前支持的版本为准，并查阅对应版本的资源文档。若公开表的日期已过且未列出可选版本，将 RFS 实际可用版本记为待核实。[RFS 版本表](https://support.huaweicloud.com/productdesc-aos/rf_02_0006.html)、[Registry 1.72.1 文档](https://registry.terraform.io/providers/huaweicloud/huaweicloud/1.72.1/docs)
- 查阅每个实际使用的资源和数据源，核对必填项、类型、默认值、互斥或条件必填规则，以及可引用的导出属性。修改已有模板时检查 `ForceNew` 和更新限制，判断是否会重建资源及影响数据。例如 `huaweicloud_compute_instance` 在 1.72.1 中要求提供镜像 ID 或名称，修改可用区会重建实例，系统盘类型还需在目标可用区可用。[ECS 资源文档](https://registry.terraform.io/providers/huaweicloud/huaweicloud/1.72.1/docs/resources/compute_instance)
- RFS 以部署身份的权限访问云资源。需要在本地用公共 Provider 执行涉及云 API 的检查时，从当前进程注入 `HW_ACCESS_KEY` 和 `HW_SECRET_KEY`，临时凭据同时提供 `HW_SECURITY_TOKEN`。优先使用默认服务端点，仅在目标站点或环境有明确要求时覆盖，并核对目标版本支持的 `endpoints` 键。[RFS 版本表](https://support.huaweicloud.com/productdesc-aos/rf_02_0006.html)、[Provider 认证与配置](https://registry.terraform.io/providers/huaweicloud/huaweicloud/1.72.1/docs)
- 现有栈事件出现 `no available release match the given constraints` 时，先核对模板约束和目标站点的版本生命周期。旧版已下线时，参考官方流程调整约束并重新部署以升级 Provider。旧执行计划可删除，再用更新后的模板生成新计划。[RFS Provider 升级说明](https://support.huaweicloud.com/productdesc-aos/rf_02_0006.html)

## 标签

采用 RFS 方案模板规范时，ECS 和使用到的 CBR Vault 使用单个 `app` 标签，值遵循 `_sac_<小写方案名>` 格式。不要把该标签机械添加到 VPC、子网、安全组或 EIP。若项目指定的 RFS 模板规范另有要求，以该项目规范为准，一个模板有且只有一个标签，一般在核心资源上。

## 参数与资源

- 仅为部署时必填或架构明确允许用户调整的配置声明变量。已确认的固定值直接写入资源，多处复用时用 `locals`。外部访问地址根据本次部署实际创建的入口及协议计算，禁止声明为用户变量。**变量面裁剪按官方同构方案密度控制**（详见 parameter-contracts.md 变量面裁剪节）：SSH/源 IP 类参数官方 632 份语料 0 份暴露，22 端口入方向在模板内固定 CIDR（VPC 网段或 CloudShell 出口 IP，按区域核实）；按流量计费的 EIP 带宽只限速不计费，硬编码不声明变量；单机建站类磁盘大小硬编码 40。建站类变量面 5~7 个。
- 填写 Provider 必填字段和架构明确指定的配置。其余可选字段沿用 Provider 默认值。可用区通常省略，交由云服务选择。服务有技术要求或架构明确指定时，直接使用已核验的可用区，部署用户无需选择。
- 变量声明类型，为可选变量设置合适的默认值，并按实际支持的范围、格式或枚举添加必要校验。跨变量关系使用适合的 `precondition`。
- 密码、令牌和 API Key 等敏感输入设为 `sensitive`，不要提供真实凭据默认值。
- 云资源名称使用可配置的统一前缀，默认取方案英文名，按用途拼接后缀，例如 `<前缀>-ecs`、`<前缀>-sg`。资源依赖优先通过资源属性引用表达。
- 迭代已上线模板时保留 Terraform 资源地址，例如 `huaweicloud_compute_instance.main`。确需改名时，随模板处理状态迁移，并检查执行计划是否会意外重建资源。
- 数据源筛选条件应与目标站点和 Region 对应。可用镜像名称、镜像 ID 和规格不能跨区域照搬。
- 安全组和访问说明与当前实际交付的服务入口一致。只有部署实现已配置 TLS 时才放行 HTTPS 入口、输出 HTTPS 地址或说明支持 HTTPS。
- 计费选项、周期和实例配置应形成一致的参数合同，避免变量接受了实际资源不支持的组合。
- 仅输出用户可直接使用的入口和交付流程明确需要的资源 ID。访问地址已经包含 EIP 时省去单独的 EIP 输出。禁止输出凭据。

## 参数校验目标

先确认参数在哪个入口被校验：

- 普通 Terraform CLI 或 plan-time 校验使用匹配类型的表达式。枚举使用 `contains`，数字范围使用数值比较，字符串格式使用 `can(regex())` 或适合的正则表达式。
- 若华为云 Solution as Code 页面要求用户输入时立即拒绝无效值，使用该页面识别的直接表达式 `length(regexall("^...$", var.parameter)) > 0`，每个独立编辑字段单独校验。不要用 `can()`、数值比较或组合布尔表达式替代此页面合同。
- 跨参数限制用资源 `precondition` 保证部署时有效。除非目标页面环境已验证支持，否则不要假设它能执行跨变量校验。
- 密码类输入标记为 `sensitive = true`。页面即时校验要求特定密码规则时，采用项目已验证的模式，并在实际页面测试正常值、边界值和非法值。
- 错误信息说明被接受的格式或范围，避免只有“输入无效”。

## 地域和部署变体

区域文件之间应先确认哪些内容是共同合同，哪些内容因站点或服务能力不同而变化。常见区域差异包括 Provider Region、镜像、软件和容器镜像来源、OBS/SWR 域名及服务可用性。每个差异都应有对应区域的事实依据。

单机、集群、CPU/GPU 或基础/增强方案可以使用独立 Terraform 入口。变体之间共享的参数和业务行为保持一致，变体专属资源与参数清晰区分。

## userdata 接口

- `user_data` 内联基础引导。**实例登录密码同时通过资源属性 `admin_pass` 与引导首行 `echo 'root:${var.ecs_password}' | chpasswd` 设置**(两处引用同一密码变量,官方主流合同);业务密码作为安装脚本位置参数传入,不进 chpasswd。程序安装、运行、服务配置和健康检查放在所在站点区域目录下 `userdata/` 的独立脚本中。引导结构见 [examples/sqlbot-intl.tf](examples/sqlbot-intl.tf) 的 `user_data` 与 [resource-recipes.md](resource-recipes.md) 的 user_data 官方形态。
- 明确 Terraform 模板变量如何进入 Shell。使用 heredoc 或 `templatefile` 时，检查 Terraform 插值与 Shell、Compose 自身变量语法不会相互误替换。
- 脚本路径、环境变量、端口、数据目录和启动方式要与 Terraform 参数及资源保持一致。
- 正式版应用安装脚本地址使用发布平台约定占位符。测试版源码保留 `{{userdata_url}}`，验证时再注入本次签发的链接，见双版本规则。

部署时间较长或需要展示引导过程的 RFS 方案可集成部署进度包装器。Terraform `user_data` 设置脚本地址、日志文件、预期日志行数和服务访问 URL，下载并运行平台 `start.sh`；同时配置 3030/TCP 安全组入口和进度 URL 输出。两版都保留相同的进度服务、端口和输出，入方向来源仍遵循双版本网络规则。脚本 URL、日志行数和服务地址应和 userdata 实际内容一致。

## 本地检查

- 运行 `terraform fmt -check -recursive`（HCL 生效）。用 `python3 scripts/check_template.py <文件> --formal|--test` 检查 Provider 合同、参数合同、占位符和已知官方笔误；正式版与测试版用 `python3 scripts/check_template.py --pair <正式版> <测试版>` 自动核对，仅允许入方向来源和安装脚本地址差异。
- 在所需 Provider 可用时运行 `terraform validate`，记录实际使用的 Provider 来源及版本。若只具备公共 Provider，可在临时副本中做字段兼容性检查。RFS 部署结果由 [方案部署验证 Skill](../../solution-validation/SKILL.md) 获取。
- 有 userdata 时运行对应 Shell 语法检查；有 Compose 文件时检查其配置解析。
- 对照双版本规则核查版本差异，并检查参数、资源、端口、输出和 README 的一致性。
- 检查完成后按 SKILL.md 输出节的六节结构生成参数设计报告 `template-parameter-design.md`：变量全量表、硬编码资源参数表、安全组三端口口径表、站点差异表、输出表、与合入版的漂移清单；数据取自模板实际内容，检查结论填实际执行结果，不留计划值。
