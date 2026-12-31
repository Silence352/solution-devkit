# DevKit 使用场景

## 服务对象与项目范围

DevKit 面向独立负责方案开发的工程师，首要目标是缩短新方案从收到需求到首次在华为云跑通的时间。同一位工程师负责需求、开发、验证和交付。DevKit 覆盖首次交付，上线后的日常维护由方案团队负责。

优先支持以下两类方案。

- 在 ECS 或 Flexus 上部署的单机开源应用，例如 Halo。
- 多节点、高可用、容器集群或使用托管数据库的方案。

## 项目怎么开展

典型输入是一份新需求和已有参考资料。先初始化项目并记录基础信息，再整理架构。开发时按项目已确认的配置实现。遇到缺少的规格、镜像、可用区等具体配置，汇总影响实施的问题，由方案负责人一次确认。 [项目初始化](skills/project-initialization/SKILL.md) · [方案需求分析](skills/solution-analysis/SKILL.md)

同一方案面向多个站点或 Region 时，共用项目根的 `architecture.md`，在其中记录各上线目标的差异及资源核验结果。站点目录相互独立：中国站在 `china/`、国际站在 `intl/`，站内按区域标识分子目录，各自存放该站点的正式版和测试版 Terraform、`userdata/`、指导手册和页面 JSON。 [Terraform 开发](skills/terraform-development/SKILL.md) · [指导手册](skills/huawei-guide-manual-writer/SKILL.md)

## 云上验证

由方案负责人指定测试账号和项目，提供具备相应权限的 AK/SK，并负责资源归属与费用。凭据由负责人集中配置在 DevKit 根目录的 `.env`，两站点按前缀字段区分，供验证工具读取。

首次云上验证通过需确认 RFS 资源栈部署成功、预期资源与输出齐全、应用初始化完成且入口可访问。使用 userdata 的方案需确认脚本执行完成。 [方案部署验证](skills/solution-validation/SKILL.md)

## 正式版 PR 提交与生产链接

测试版云端验证通过后，将正式版 Terraform 与 userdata 提交 PR 至 `huaweicloud-samples/solution-as-code-internal`，合入并经平台发布后获得生产 OBS 链接。链接验证可访问后保存到项目根 `obs-links.md`，按站点与上线目标分节，供后续手册与页面 JSON 的部署入口使用。 [Terraform PR 提交](skills/terraform-pr-submission/SKILL.md)

## 上线交付

交付 Terraform 双版本、userdata、指导手册、验证结论和生产 OBS 链接。中国站与国际站分别交付各自目录下的 Terraform、userdata、手册与页面 JSON。指导手册写完后，按上线目标在站点目录的 `pages/` 下生成详情页和部署页 JSON，供 Chrome/Edge 的页面模板快速编辑器 v1.3 导入。页面使用已确认的架构图和部署入口配置，部署页 `templateUrl` 使用已确认的生产模板链接。指导手册的截图保留图注与补图位置，由用户补充。 [页面构建 Skill](skills/solution-page-skill/SKILL.md) · [编辑器 JSON 格式](skills/solution-page-skill/references/editor-json-format.md)

## Quickstart 任务复盘

任务交付或终止后，使用[研发复盘 Skill](skills/quickstart-retrospective/SKILL.md)整理项目经验和 DevKit 改进候选。

[Quickstart 工作流适配和角色边界](QUICKSTART.md) · [独立方案审查](skills/solution-code-review/SKILL.md)
