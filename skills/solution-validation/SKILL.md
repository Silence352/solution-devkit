---
name: solution-validation
description: 使用华为云 RFS 对已完成的解决方案 test Terraform 和 userdata 进行真实部署验证
metadata:
  short-description: 上传 userdata 到私有 OBS 并验证 RFS 测试部署
---

# 方案部署验证

当用户要求对 Terraform 和 userdata 做真实华为云部署测试时使用本 Skill。该流程会上传文件到 OBS 私有桶并创建真实云资源。它与本地格式检查、Terraform 语法校验和架构查询不同。

本流程通过 OpenCode 调用本 Skill 执行一次部署验证。使用 `skills/hcloud/SKILL.md` 配置 KooCLI 和核对云资源参数。RFS 操作使用 KooCLI，OBS 上传及预签名链接使用 obsutil。

## 开始前

1. 阅读项目 `project.yaml`、已确认的 `architecture.md`、正式版和测试版 Terraform，以及 `userdata/`。
2. 确认 `test.tf` 由正式版派生。业务资源、业务变量、部署观测服务和输出保持一致，测试版只收敛入方向来源，并在 userdata URL 位置保留 `{{userdata_url}}` 标记。
3. 检查 `hcloud version` 和 `obsutil version`。如果命令缺失或未认证，使用 `skills/hcloud` 进行配置。
4. 由方案负责人按项目站点提供测试凭据，集中配置到 DevKit 根目录的 `.env`。中国站加载 `HCLOUD_CHINA_AK`/`HCLOUD_CHINA_SK`，国际站加载 `HCLOUD_INTL_AK`/`HCLOUD_INTL_SK`，供 KooCLI 和 obsutil 使用，不在对话、命令参数、项目文件或日志中传递凭据。只验证单站点时只填对应一段；两站共用同一测试账号时两段填同一组值。
5. 从项目材料读取站点和 Region，核实本次使用的测试项目 ID、OBS endpoint 与测试机出口 IPv4 地址。检查测试版业务端口和观测端口均仅放行该地址的 `/32`。

## 上传并生成 userdata 临时链接

1. 本地准备测试包，列出本次要上传的 test Terraform、userdata、Compose 和必要依赖，以及将创建的 Stack、Region、资源和清理动作。
2. 在上传任何对象前向用户展示测试范围、费用类别、对象路径、共享链接 1 小时有效期、Stack 资源和清理计划，取得本次验证的明确确认。该确认覆盖本次测试包上传、Stack 创建及对应的测试资源/对象清理。
3. 为本次测试创建独立对象前缀，例如 `solution-dev/<project>/<run-id>/userdata/`。固定使用私有桶 `solution-dev`，不修改桶 ACL 或对象 ACL。
4. 仅上传本次测试需要的 userdata、Compose、依赖和 RFS 所需的测试模板。检查对象路径与本次方案匹配。
5. 使用本机 `obsutil` 为私有对象生成仅允许 GET 的预签名共享链接，有效期设为 3600 秒。先通过当前版本帮助确认精确命令及过期时间参数。userdata 与 RFS 模板分别需要 URI 时，分别签发链接。
6. 安装脚本、Compose 和其他应用部署文件作为独立文件上传到 OBS。Terraform 内联基础引导，通过 URL 获取并执行安装脚本。将安装脚本链接临时注入 `test.tf` 的 `{{userdata_url}}` 标记，生成权限为当前用户可读写的临时测试模板。不要把链接写回正式版或仓库中的 `test.tf`。

共享链接是持有者可访问对象的临时凭据。不要写入 `.env`、Git、日志、终端报告或普通 handoff。避免在终端打印链接。记录对象 key 和过期时间即可。

## RFS 部署测试

1. 使用 `hcloud RFS --help` 和 `hcloud RFS CreateStack --help` 确认 Region、项目、Stack 名、模板来源和参数选项。优先使用一次性且可识别的测试 Stack 名。按 RFS 支持方式提交刚生成的测试模板，不使用正式版模板替代。
2. 提交一次，不自动重试。超时或结果不确定时先按请求 ID/Stack 名查询状态，避免重复创建资源。
3. 将密码等用户输入作为 RFS 模板变量传入。本项目测试统一使用 `Huawei@@123`，通过 RFS `vars_structure` 传入；不要把密码写入 Terraform 文件、命令日志或验证报告。
4. 使用 KooCLI 查询 Stack 状态、事件和输出。确认 Stack 部署成功、预期资源和输出齐全，再检查应用入口可访问。方案使用 userdata 时，依据初始化日志、部署进度或方案约定的完成信号确认脚本执行完成。分别记录 RFS 状态和应用检查结果。
5. 如果 userdata 在预签名链接到期前未启动下载，检查 Stack 事件。需要重试时先清理当前测试 Stack/对象，再生成新的 3600 秒链接和新的测试模板，并对新的云端操作重新确认。

## 测试后清理

- 按已确认的本次清理范围删除测试 Stack 与该 run-id 前缀下的 OBS 对象，不删除 `solution-dev` 桶或其他前缀对象。查询确认 Stack 已删除或列出残留资源，并确认该前缀下无本次测试对象。OBS 对象删除后，预签名链接因对象不存在而失效；未删除的链接最多在签发后 3600 秒过期。
- 删除本地临时测试模板和注入的 URL。报告只记录对象 key、链接过期时间、Stack ID、测试结果和清理状态，不记录共享链接或凭据。

## 结果记录

在项目 `architecture.md` 的区域资源核验或验证记录中摘要记录测试日期、站点/Region、test Terraform 文件、Stack 状态、业务健康检查结果、OBS 对象前缀、共享链接时效和清理结果。区分创建成功、服务健康和应用功能验收结论。

## 验证通过后的下一步

测试版云端验证通过后，下一步是按 [Terraform PR 提交 Skill](../terraform-pr-submission/SKILL.md) 将正式版 Terraform 与 userdata 提交 PR，合入发布后获取并记录生产 OBS 链接。验证 Skill 本身不做 PR 提交。
