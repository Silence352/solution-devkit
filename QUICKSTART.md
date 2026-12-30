# Quickstart 角色接入约定

适用于 n8n 编排的模板库任务。使用下述约定替代独立项目工作流中不适用的步骤。其他接入方仍可使用原始流程。

- 需求与架构角色从任务读取五项信息，在指定的 solutions 分类目录维护 manifest、architecture.md、README.md 和 CHANGELOG.md。缺少站点及地区时使用国际站新加坡。缺少区域资源事实时标为未核实，不猜测报价。实测后只补充有证据的结论。
- 开发角色共同负责 RFS 和 UserData。使用 intl 或 china 站点目录，区域参数化，每站点一个正式 HCL，脚本置于同站点 userdata 目录。不要创建额外的项目根、区域子目录、双版本模板、网站页面或 ZIP。测试参数由外部测试步骤提供。
- 使用[独立审查](skills/solution-code-review/SKILL.md)核对候选内容。测试角色读取受控步骤返回的云测证据。没有测试凭据或报告时返回待配置或待补证据，不得把静态检查当作真实云测。
- 由 n8n 经受控步骤管理 GitHub、OBS、资源部署和释放。各 Codex 角色不读取云凭据，不向外部系统写入。复盘角色只在独立 DevKit 工作区生成改动，按[复盘规范](skills/quickstart-retrospective/SKILL.md)验证，通过单独 PR 等待人工合并。
