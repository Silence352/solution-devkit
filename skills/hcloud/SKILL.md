---
name: hcloud
description: 指导配置华为云 KooCLI，并核实目标 Region 的镜像、可用区、ECS 和 Flexus X 规格、配额及 RFS Stack
metadata:
  short-description: 查询架构设计所需的华为云区域资源事实
---

# 华为云查询与 RFS 操作

当架构分析或 Terraform 设计需要核实华为云镜像、可用区、ECS 规格或配额时使用本 Skill。常规能力是只读查询。

## 配置 KooCLI

1. 检查当前操作系统和 CPU 架构，按华为云官方 KooCLI 安装文档下载匹配的安装包（https://support.huaweicloud.com/qs-hcli/hcli_02_003.html）。解压后将 `hcloud` 可执行文件安装到 PATH 中可访问的位置；按官方文档设置执行权限或完成安装步骤。Windows 使用对应平台的安装说明，不套用 Linux 命令。
2. 在 DevKit 根目录将 `.env.example` 复制为 `.env`（已有 `.env` 时直接使用），由方案负责人按目标站点填写 `HCLOUD_CHINA_AK`/`HCLOUD_CHINA_SK`（中国站）或 `HCLOUD_INTL_AK`/`HCLOUD_INTL_SK`（国际站），两站点集中在同一文件。从方案子目录执行时，仍读取 DevKit 根目录的 `.env`。
3. 在当前进程安全加载 AK/SK，检查是否已配置时只报告有无，不回显值。使用这两个值分别配置 KooCLI 和 obsutil 的本地认证。两个工具可能采用不同配置入口，按各自安装版本的官方帮助写入权限受限的本机凭据配置。
4. 不要把 AK/SK 放入命令参数、Terraform、项目材料、提交记录、日志或评估报告。KooCLI 与 obsutil 配置完成后，查询过程复用各自的本地认证配置。
5. 通过 `hcloud version` 确认安装成功，并使用 `hcloud --help`、`hcloud configure --help` 查看当前版本的帮助。若命令未找到，检查安装包架构、可执行文件权限和 PATH 后按官方 CLI 文档修复。
6. 开始查询前确认方案名、目标站点、Region 和查询目的。不要自动切换 Region。

如果本机没有 `hcloud`、认证未配置或查询失败，说明具体缺项，并引导用户完成本地配置或从华为云控制台取得相同事实。不要根据旧模板填入镜像或规格值。

## 只读查询范围

仅查询架构和实现决策需要的事实，例如：

- IMS 镜像：镜像 ID、名称、操作系统版本、架构、可见性和 Region。
- ECS 容量：可用区、规格 ID、vCPU、内存、GPU 能力和项目配额。

KooCLI 的服务名、操作名、参数及输出选项以本机安装版本为准。每项查询前使用 `hcloud <服务> --help` 选择实际支持的只读操作，再对目标 Region 查询。先用镜像名称和需求筛选候选，再用返回的镜像 ID 和规格 ID 核对详情。

本 Skill 的查询部分保持只读，不执行资源创建、修改、删除。OBS 上传、共享链接签发及 RFS `CreateStack` 只在调用 `solution-validation` 工作流时进行，并遵循该 Skill 的部署确认和清理流程。

### Flexus X 实例

- 在目标站点的 Flexus X 购买页核对 Region、可用区、计算架构、性能模式和可选的 vCPU/内存组合。将核实的部署规格编码写入架构文档。官方 API 的默认模式示例为 `x1.2u.4g`，性能模式使用 `x1e` 前缀。 [购买 Flexus X 实例](https://support.huaweicloud.com/usermanual-flexusx/server_create_0000.html) · [规格命名](https://support.huaweicloud.com/api-flexusx/api_0001.html)
- 已知规格编码时，用 `hcloud ECS ListFlavors --cli-region <Region> --flavor_id <规格ID>` 辅助核对。枚举时按 `marker` 翻页，并用规格 ID 或 `advanced_smb` 分类筛选。可用 `hcloud ECS ListFlavorSellPolicies` 按规格、可用区和计费方式辅助查询。查询无匹配时，以目标购买页显示为准，仍缺证据则标记为待确认。 [规格查询](https://support.huaweicloud.com/api-ecs/zh-cn_topic_0020212656.html) · [销售策略](https://support.huaweicloud.com/api-ecs/ecs_02_0403.html)
- Flexus X 与 ECS 共用实例数、vCPU 和内存配额。用 `hcloud ECS ShowServerLimits --cli-region <Region> --project_id <项目ID>` 查询目标项目的总量和已用量，按剩余配额对照部署需求，内存单位为 MiB。也可在控制台的「服务配额」查看 ECS 配额。 [Flexus X 配额限制](https://support.huaweicloud.com/productdesc-flexusx/pd_01_0005.html) · [ECS 配额查询](https://support.huaweicloud.com/api-ecs/ecs_02_0801.html)

在 `architecture.md` 中分别记录规格与可售性、项目配额和各自来源。报价使用价格计算器查询，其规格编码与部署使用的规格 ID 分别记录。

## 结果记录

把查询摘要写入方案 `architecture.md` 的“区域资源核验”部分，至少记录查询日期、站点、Region、命令/操作、镜像 ID 与操作系统/架构、可用区、规格 ID 与 vCPU/内存，以及配额是否满足。只记录与方案决策相关的返回值，不复制完整响应或敏感字段。

区分查询事实与设计结论。镜像和规格存在不代表配额一定满足，控制台/CLI 查询结果也不代表 RFS 已成功部署。查不到或无法配置时，将对应值标为“待确认”，不要填写推测的 ID。

## 下一步

- 架构设计阶段由 `skills/solution-analysis/SKILL.md` 使用这些事实完善 `architecture.md`。
- Terraform 开发阶段由 `skills/terraform-development/SKILL.md` 读取架构记录中的已确认镜像、规格和 Region。
- 真实部署测试由 `skills/solution-validation/SKILL.md` 协调 `hcloud`、`obsutil` 和临时 OBS 共享链接。
