---
name: userdata-development
description: 为华为云解决方案编写和维护 ECS userdata、Shell 部署脚本及 Compose 配置
metadata:
  short-description: 编写可靠且可检查的云上初始化脚本
---

# userdata 开发

当方案需要在 ECS 或其他计算实例启动时安装软件、准备数据或启动应用，使用本 Skill。开发前读取项目 `architecture.md` 和 `project.yaml`，Terraform 参数、网络端口和应用依赖以项目事实为准。

脚本结构、部署可靠性、依赖下载和验证方法见 [references/userdata-method.md](references/userdata-method.md);区域化依赖源含 Docker 安装源、镜像加速器、SWR、软件源、模型打包见 [references/regional-sources.md](references/regional-sources.md);完整黄金样例见 [references/examples/](references/examples/)。

## 开发步骤

1. 明确目标操作系统、架构、权限、启动方式、输入配置、数据目录和服务端口。
2. 按职责拆分预检查、依赖安装、应用部署、服务启动和验证步骤。
3. 处理重试、重复执行和失败退出，使脚本失败时给出可定位的信息。
4. 若使用 Docker Compose，保持镜像、端口、卷、环境变量和健康检查与 Terraform 和架构方案一致。
5. 检查脚本语法、变量引用、敏感值权限以及依赖来源。

## 实现要求

- Terraform 的 `user_data` 保留基础引导，包括实例密码设置或传递、环境变量和下载执行。应用安装、配置、启动和健康检查通过 `userdata/` 中的独立脚本执行。
- 脚本使用 Bash 时启用严格错误处理，并明确需要 root 的场景。
- 对系统版本、CPU 架构、磁盘空间、必需命令和必需输入做适量预检查。
- 外部下载设定明确版本或来源，使用有限重试；有可用摘要时验证文件完整性。
- 通过安全文件权限管理凭据和配置。日志中不打印密码、Token 或 API Key。
- 服务以 systemd 或容器重启策略等可管理方式运行，并通过实际健康检查确认就绪。
- 区域相关下载地址按项目站点和 Region 配置,不从其他区域样例直接复制;依赖源选型含中国站 Docker 换源与镜像加速器见 [references/regional-sources.md](references/regional-sources.md)。
- 本地验证脚本语法,`bash -n`,新交付脚本用 `scripts/check_userdata.py` 检查安全与可靠性规则;有 Compose 时验证 Compose 配置。不能把静态检查描述成云端部署验证。

实现过程不改变已确认架构中的规格、网络、端口、数据行为和双版本共同合同。双版本共享规则参见 `skills/terraform-development/references/dual-version.md`。实现需变更这些内容时，先更新架构方案并取得用户确认。
