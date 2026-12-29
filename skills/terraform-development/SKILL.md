---
name: terraform-development
description: 根据已确认的华为云架构方案编写正式版和测试版 Terraform 模板
metadata:
  short-description: 按双版本规则开发华为云 Terraform 模板
---

# Terraform 开发

当用户要求实现华为云解决方案 Terraform 时使用本 Skill。项目应已有用户确认的 `architecture.md` 和初始化信息 `project.yaml`。

双版本要求见 [references/dual-version.md](references/dual-version.md)，Terraform 结构和参数设计见 [references/terraform-method.md](references/terraform-method.md)。交付格式为 HCL `.tf`——发布管线（solution-as-code-internal 的 CI）的 directory-structure 规则要求每个站点目录至少含一个 `.tf` 文件，terraform-policy 检查器不识别 `.tf.json`，**`.tf.json` 会被 CI 拒绝**。语法、Provider 生产合同和区域端点表见 [references/tfjson-conventions.md](references/tfjson-conventions.md)（其 JSON 表达式规则同样适用于理解 `${...}` 插值的由来）；变量标准写法见 [references/parameter-contracts.md](references/parameter-contracts.md)，高频资源字段配方见 [references/resource-recipes.md](references/resource-recipes.md)。完整黄金样例及注解见 [references/examples/](references/examples/)。本 Skill 的全部参考内容自包含于本目录，开发时不需要读取外部仓库。

## 开发顺序

1. 阅读项目的 `architecture.md`、`project.yaml` 和参考资料，确认资源、区域、网络、端口、数据和应用依赖。需要 ECS 时先检查“区域资源核验”中的镜像、可用区、规格和配额。若信息待确认，按 [skills/hcloud/SKILL.md](../hcloud/SKILL.md) 指引完成只读查询或让用户提供已核实结果，不猜测资源 ID。
2. 按目标站点核实 RFS 当前支持的 Provider 版本，确定最低版本约束。根据目标版本的官方资源和数据源文档核对参数、导出属性及更新行为。版本选择、字段核对和认证方式见 [Provider 版本与字段](references/terraform-method.md#provider-版本与字段)。
3. 编写正式版 Terraform，HCL 格式，文件名使用短名 `<方案简称>.tf`（中国站）与 `<方案简称>_intl.tf`（国际站），方案目录已表达方案身份与区域归属，文件名不重复方案全名。每个站点目录必须至少含一个 `.tf` 文件——这是发布管线 CI 的硬性要求。正式版面向方案发布，平台发布后才会替换的地址使用约定占位符。
4. 从正式版派生测试版，文件名使用 `-test` 后缀，如 `halo-test.tf`、`halo_intl-test.tf`。测试版 userdata 地址位置使用 `{{userdata_url}}` 标记，不写入长期有效或临时签发的 URL。只修改参考规则允许的测试环境差异。文件存放在所在站点的区域目录 `projects/<方案英文名>/china/<区域标识>/` 或 `projects/<方案英文名>/intl/<区域标识>/`，对应站点的 `userdata/` 也在同一区域目录下，两站点交付物相互独立。测试版留在 DevKit 项目内用于验证，不进 PR。
5. 检查两版的资源定义、业务参数、Provider 参数、应用部署合同、观测能力和输出保持一致，差异仅限入方向来源和安装脚本地址形式。
6. 对项目内 Terraform 文件执行 `terraform fmt -check -recursive`（HCL 文件 fmt 生效），运行 [scripts/check_template.py](scripts/check_template.py) 做结构与双版本一致性检查——正式版与测试版用 `--pair` 核对，仅允许入方向来源和安装脚本地址两处差异——并根据现有环境运行可用的本地校验（Provider 可用时 `terraform validate`）。记录未执行的检查和原因。

检查器支持单文件和由多个 `.tf` 组成的模块目录。对模块传入根目录，检查器会合读该目录中的 HCL 文件，不递归扫描子模块。使用 `--formal` 和 `--test` 做单版检查，识别 [RFS 禁用的 Terraform 函数](https://support.huaweicloud.com/intl/en-us/tr-aos/rf_05_0028.html)，例如 `file()`、`filebase64()` 和 `templatefile()`。需要传递 Compose 等启动配置时，可由同一份自包含安装脚本生成。

## 编写要求

- Terraform 资源和变量对应已确认的架构方案，不自行添加未经确认的服务。
- 仅将部署时必填或架构明确允许调整的配置声明为变量。资源名称前缀可配置，默认使用方案英文名。可用区通常交由 Provider 选择，外部访问地址由实际部署入口计算。**用户不需要配置的字段不声明变量**（官方语料证据）：SSH/源 IP 类参数零暴露，22 端口入方向固定 CIDR（CloudShell 出口 IP：中国站 `121.36.59.153/32`、国际站 `119.8.185.245/32`，**22 端口禁止 `0.0.0.0/0`**——官方 632 份仅 2 份且属已知缺陷）；按流量计费的 EIP 带宽硬编码；建站类磁盘硬编码；变量面密度与官方同构方案对齐，见 [变量面裁剪](references/parameter-contracts.md#变量面裁剪官方-0-份暴露的参数不声明)。
- 变量 `description` 按官方高频整句照抄、只替换方案特定值（多句式三段结构：定位句。取值范围：范围。默认为值。）；句号结尾；密码类标配三个半句；不自造术语；官方整句模板见 [description 风格](references/parameter-contracts.md#description-风格)。安全组规则的 `description` 用官方高频句（“允许SSH远程连接Linux弹性云服务器”49 份逐字一致、“允许使用HTTP协议访问网站”20 份），带句号。
- HCL 模板的 `#` 注释仅用于必要的结构性说明（资源用途、双版本差异标记），不写冗余注释；user_data 内不写说明性注释，仅保留 `#!/bin/bash` 解释器声明。参数和输出描述简洁，反映当前实际交付的能力。
- 端口、安全组、应用配置与实际监听保持一致。仅输出用户可直接使用的入口及流程明确需要的资源 ID。
- 迭代已上线模板时保留 Terraform 资源地址。确需重命名时，随模板处理状态迁移。
- 对区域相关的镜像、规格和服务能力按目标站点及地区核实，不从其他地区样例推断。
- 凭据不写入 Terraform 源码、示例文件或版本控制。
- Terraform 修改涉及 `userdata/`、启动流程或外部依赖时，保持两版应用行为一致，并同步检查相关说明。

## 输出

交付正式版和测试版 Terraform 文件，并在项目目录写入一份参数设计报告 `template-parameter-design.md`，同时向用户说明两版各自的适用场景、允许差异、使用前需要替换或确认的值，以及实际执行过的本地检查。

参数设计报告是模板交付的必选产物，固定六节结构（以 halo 项目的 `template-parameter-design.md` 为黄金样例）：

1. **头部**：日期、对象（两站四份文件清单）、已吸收的历轮整改记录、回归基线（fmt/check/validate 结论）。
2. **一、用户可配置变量**：全量表，列为 `变量/类型/必填/默认值/取值范围与校验/description 要点`；表后用引用块记录已裁剪变量（裁剪为固定值的项）与变量面对齐官方同构方案的密度结论。
3. **二、固定硬编码资源参数**：表列 `资源/参数/值`，覆盖 VPC/子网网段、安全组、镜像数据源、系统盘、agent_list、tags、EIP bandwidth（charge_mode/share_type/size）、user_data 引导合同（chpasswd 首行、HWSAC 五变量、start.sh 流程）。
4. **三、入方向安全组规则三端口口径**：表列 `端口/规则描述/正式版来源/测试版来源`；22 端口写 CloudShell 出口 IP（cn `121.36.59.153/32`、intl `119.8.185.245/32`），业务与进度端口正式版 `0.0.0.0/0`、测试版收敛测试机 `/32`；表后注 22 端口零容忍门禁依据。
5. **四、站点差异**：表列 china vs intl 的 provider 块/22 端口 CIDR/安装脚本占位符/userdata 站点行为/双版本差异。
6. **五、输出**：全部 output 及语义；**六、与已合入版的漂移清单**（首次交付时写“无合入版基线”）：差异表列 `差异项/合入版/当前版`，漂移定性为收敛性与合规性修正，建议以跟进 PR 同步。

报告事实来源：变量/资源/规则均从两站四份模板实际内容提取，禁止写计划值；检查结论填实际执行结果。

本 Skill 负责 Terraform 实现，不执行真实云资源创建。测试版的存在不代表已经完成云端部署测试。

真实部署验证使用 `skills/solution-validation/SKILL.md`。私有 OBS 共享链接通过敏感变量传入，不写进发送给 RFS 的模板。模板中可保留 `{{userdata_url}}` 作为待替换的变量默认标记，部署时通过加密的变量覆盖它。
