# trace — 快速搭建跨平台的AI记忆系统（aims-aislt）

> 示例产物的溯源说明。生成时写入交付目录，不属于页面 JSON。

## 使用的输入

- `index-entry.json`：标题、详情页/部署页 URL、5 个操作手册章节及 URL
- `documents/aims-aislt/aims_01.md`（方案概述）、`aims_02.md`（资源与成本规划）、
  `aims_05.md`（快速部署）、`aims_06.md`（开始使用）、`aims_07.md`（快速卸载）
- `templates/*.json`：仅用于字段形态与常量，未使用其中的示例数字

## 关键字段来源

| 字段 | 取值 | 来源 |
| - | - | - |
| banner.title | 快速搭建跨平台的AI记忆系统 | index-entry.title |
| banner.description | Mem0 长期记忆系统说明 | aims_01「应用场景」 |
| cards.scene / advantages | 3 条场景、3 条优势 | aims_01 小标题 |
| architecture.items | Flexus X 实例、EIP、VPC | aims_01「方案架构」 |
| price | ￥0.702 | aims_02 合计（按需 1 小时） |
| duration | 部署时长：10分钟 | aims_05「请耐心等待 5~10 分钟左右」取上限 |
| sidebar.steps | 5 步 | index-entry.deployments[0].manualDocuments |
| shortcuts items | 3 个产品 | architecture.items + product-catalog.json |

## MISSING / 降级

- `noticeHtml`：文档无独立"部署须知"章节，按 aims_01 前置条件归纳，保守保留三条通用须知。
- `extensions`：示例仅保留 3 个相关方案，链接取自目录条目，未使用外部页面文案。
