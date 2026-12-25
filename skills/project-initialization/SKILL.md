---
name: project-initialization
description: 初始化华为云解决方案项目，收集最小项目信息并生成项目工作区
metadata:
  short-description: 使用最少信息创建华为云方案项目工作区
---

# 项目初始化

当用户提出新的华为云解决方案需求并要求初始化项目时使用本 Skill。

## 必须确认的信息

初始化前必须逐项向用户确认以下信息：

1. 方案名
2. 方案名英文
3. 一级场景
4. 上线站点，只能选择 `中国站` 或 `国际站`
5. 上线地区，例如 `北京四`，按用户提供的华为云区域名称记录

参考资料是可选信息，可以是本地文件、目录或 URL。没有参考资料时也可以初始化。

不要要求用户提供其他初始化信息。部署规格、网络拓扑、端口、依赖、价格、Terraform 资源和 userdata 内容属于后续工作。

## 初始化脚本

使用 `scripts/init_project.py` 创建项目。默认以交互方式提问，只有用户已经明确提供全部必填信息时才使用命令行参数跳过提问。

```bash
python3 skills/project-initialization/scripts/init_project.py --root /path/to/devkit
```

脚本创建以下最小内容：

```text
projects/<方案英文名>/
├── project.yaml
├── china/                    # 站点目录，初始化时按上线站点创建，二选一
└── materials/
    ├── requirements.md
    └── sources/             # 提供本地参考资料时创建
```

`project.yaml` 只记录方案中文名、英文名、一级场景、站点、地区和参考资料。`requirements.md` 保存同一组已确认信息，便于后续工作读取。脚本不创建架构文档、Terraform、userdata、阶段状态或交接文件。后续新增上线站点时，在项目下补建对应 `china/` 或 `intl/` 目录。项目目录的完整目标结构：

```text
projects/<方案英文名>/
├── project.yaml              # 项目基础信息，全项目共用
├── architecture.md           # 架构文档，多站点多 Region 共用一份
├── obs-links.md              # 生产 OBS 链接，按站点分节
├── materials/
├── china/                    # 中国站独立交付物
│   ├── <区域标识>/            # 每个上线地区一个子目录
│   │   ├── <方案英文名>-<区域标识>.tf
│   │   ├── <方案英文名>-<区域标识>-test.tf
│   │   └── userdata/
│   ├── guide-manual.md       # 中国站手册
│   └── pages/                # 中国站页面 JSON
└── intl/                     # 国际站独立交付物，结构同上
    ├── <区域标识>/
    ├── guide-manual.md
    └── pages/
```

中国站与国际站的 userdata、Terraform 模板、手册和页面各自独立存放在各自站点目录内；`project.yaml` 与 `architecture.md` 在项目根共用。

## 输入规则

- 方案英文作为项目目录名，规范化为小写连字符形式。
- 站点只接受 `中国站`、`中国`、`china`、`国际站`、`国际` 或 `international`，并统一保存为 `中国站` 或 `国际站`。
- 地区必须是非空文本，不替换用户提供的区域名称。
- 本地参考资料必须存在。脚本复制文件或目录到 `materials/sources/`，URL 只记录到清单，不自动下载。
- 已存在的同名项目默认拒绝覆盖。

## 输出后的检查

初始化完成后检查 `project.yaml` 和 `materials/requirements.md`，确认五项必填信息与用户确认内容一致，再进入后续需求分析。
