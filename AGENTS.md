# Repository Guidelines

## 目录与职责

- `skills/<skill-name>/SKILL.md` 是各任务入口。维护配套的 `references/`、`scripts/` 和 `agents/openai.yaml` 时，同步核对入口中的路径。页面 JSON 模板和示例位于 `skills/solution-page-skill/templates/` 和 `examples/`。
- 初始化时自动创建 `projects/<方案英文名>/` 与站点目录 `china/` 或 `intl/`，用于存放该方案的 `project.yaml`、`architecture.md` 与站点交付物。`project.yaml` 与 `architecture.md` 在项目根共用；各站点目录内存放该站点的 Terraform、`userdata/`、指导手册和页面产物，站内按上线地区区域标识再分子目录。`templates/` 预留共用模板。 [DevKit 使用场景](README.md) · [编辑器 JSON 格式](skills/solution-page-skill/references/editor-json-format.md)

## 从零开始的方案流程

按以下顺序推进一个新方案。后续阶段以之前确认的项目事实和架构为输入。

若任务已指定 QuickStart 为目标仓库，且范围只涵盖代码开发和验证，使用目标仓库的方案目录与校验约定，复用以下流程的前五步。将代码和验证结果交到 QuickStart，后续正式提交、生产 OBS、指导手册和页面工作按任务范围安排。可复用的经验通过单独的 DevKit PR 回写。

1. **初始化项目**。使用 [项目初始化 Skill](skills/project-initialization/SKILL.md) 收集方案中文名、英文名、一级场景、上线站点和地区，可添加参考资料。脚本在 `projects/<方案英文名>/` 下创建 `project.yaml` 和需求材料。
2. **整理并确认需求架构**。使用 [方案需求分析 Skill](skills/solution-analysis/SKILL.md) 阅读需求和参考资料，整理产品运行方式、网络入口、数据持久化、外部依赖和待确认项，生成 `architecture.md`。需要 ECS 或 Flexus X 时，用 [hcloud Skill](skills/hcloud/SKILL.md) 查询目标站点和 Region 的镜像、规格、可用性与配额。需要估算费用时用 [价格查询 Skill](skills/query-huawei-cloud-prices/SKILL.md)。方案负责人确认架构方向后再进入实现。多站点或多 Region 共用一份架构文档，按上线目标分别记录资源核验结果。
3. **实现 Terraform 和 userdata**。按已确认的 `architecture.md` 和 `project.yaml`，分别使用 [Terraform 开发 Skill](skills/terraform-development/SKILL.md) 和 [userdata 开发 Skill](skills/userdata-development/SKILL.md)。每个上线目标交付正式版和测试版 Terraform，测试版只包含约定的测试网络来源与 userdata URL 标记。站内按上线地区在 `china/<区域标识>/` 或 `intl/<区域标识>/` 下存放该目标的 Terraform 双版本与 `userdata/`，两站点交付物相互独立；`architecture.md` 在项目根共用，按上线目标分别记录资源核验结果。同步核对资源参数、端口、userdata、应用启动方式、数据行为和输出。
4. **完成本地检查**。对正式版和测试版运行 `terraform fmt -check`，Provider 可用时运行 `terraform validate`。对 Shell 脚本运行 `bash -n`，有 Compose 时检查 Compose 配置。记录没有执行的检查及原因。此时的静态检查不等于云上部署验证。
5. **先做测试版云上部署验证**。Terraform 和 userdata 完成后，下一步使用 OpenCode 执行 [方案部署验证 Skill](skills/solution-validation/SKILL.md)。由方案负责人提供测试账号、项目和 AK/SK，并在开始前确认测试范围与费用。验证流程将 userdata 上传到私有 OBS，生成短时预签名链接，经加密的敏感变量传给 RFS。检查资源栈、输出、userdata 执行结果和应用入口。保留验证结论，清理测试资源及 OBS 对象。若失败，先修复实现并重新验证。
6. **提交正式版 PR 并记录生产 OBS 链接**。测试版云端验证通过后，使用 [Terraform PR 提交 Skill](skills/terraform-pr-submission/SKILL.md) 将正式版 Terraform 模板与 userdata 提交 PR 至 `huaweicloud-samples/solution-as-code-internal`。PR 合入并经平台发布后，获取正式版模板与 userdata 的生产 OBS 链接，用公开 GET 验证可访问后保存到项目根 `obs-links.md`，按站点与上线目标分别记录。链接未发布或不可确认时如实标注待补充，不编造。该链接供后续手册部署入口与页面 JSON 的 `templateUrl` 使用；未拿到确认链接前不进入页面 JSON 生成。
7. **查询最终报价并编写两站点手册**。实现与部署结果确认后，使用 [华为云指导手册 Skill](skills/huawei-guide-manual-writer/SKILL.md)，并通过价格查询 Skill 获取最终资源规格对应的参考报价。中国站和国际站分别生成中文指导手册，写入 `china/guide-manual.md` 与 `intl/guide-manual.md`。内容依据确认的架构、实际参数、验证结果和生产 OBS 链接。截图留空并交由用户补充，未核实信息明确标注待补充。
8. **生成方案实践页面 JSON**。手册完成后，按上线站点和 Region 使用 [方案页面构建 Skill](skills/solution-page-skill/SKILL.md) 在 `china/pages/` 与 `intl/pages/` 下分别生成详情页与部署页 JSON，部署页 `actionUrl` 的 `templateUrl` 参数使用第 6 步记录的生产 OBS 模板链接，运行随附校验器。输出供页面模板快速编辑器导入，不在此流程自动保存或发布页面。
9. **交付**。交付架构文档、各站点 Terraform 双版本、userdata、验证结论、生产 OBS 链接、两站点指导手册和对应页面 JSON。说明适用的站点与 Region、待补充素材和未执行检查。

## 本地开发与验证

从开发包根目录运行相应命令。

- `python3 skills/project-initialization/scripts/init_project.py --root .` 交互创建项目。
- `terraform fmt -check <模板.tf>` 检查格式。正式版和测试版各自校验，Provider 可用时在对应工作目录运行 `terraform validate`。
- `bash -n <脚本.sh>` 检查 userdata 语法。
- 页面 JSON 修改后，运行页面构建 Skill 的校验器。以下命令使用仓库自带示例。

```bash
python3 skills/solution-page-skill/scripts/validate_output.py \
  --detail skills/solution-page-skill/examples/aims-aislt/detail.json \
  --deployment skills/solution-page-skill/examples/aims-aislt/deployment.json \
  --catalog skills/solution-page-skill/references/product-catalog.json
```

## 写作与命名

Skill 指令用中文，目录名用小写连字符。遵循相邻代码风格，Python 用四空格，页面 JSON 用 UTF-8 和两空格缩进，字段名和枚举沿用模板。站内目录按 `projects/<方案英文名>/<站点目录>/<区域标识>/` 组织，站点目录固定为 `china/` 或 `intl/`。Terraform 交付格式为 HCL `.tf`（发布管线 CI 硬性要求，`.tf.json` 会被拒），文件按短名 `<方案简称>.tf` 和 `<方案简称>_intl.tf` 命名，测试版加 `-test` 后缀，存放在所在站点区域目录下。以正式版派生测试版，两版差异限于入方向来源与安装脚本地址。

## 云上验证与提交说明

测试凭据由方案负责人集中配置在 DevKit 根目录的 `.env`，首次配置可复制同目录的 `.env.example`。两个站点在同一文件按前缀区分：中国站用 `HCLOUD_CHINA_AK`/`HCLOUD_CHINA_SK`，国际站用 `HCLOUD_INTL_AK`/`HCLOUD_INTL_SK`；只验证单站点时填对应一段，两站共用测试账号时两段填同一组值。AK/SK、签名链接和 Terraform State 仅在各自的运行环境使用。按 [部署验证 Skill](skills/solution-validation/SKILL.md) 使用 KooCLI 和 obsutil，核对资源栈、输出、应用入口和 userdata 完成状态，并记录清理结果。

提交标题用简短动词描述改动。提交评审时说明变更范围、已执行的验证和结果，涉及上线差异时注明站点和 Region。
