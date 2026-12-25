# 格式与视觉（style）

> 只写"长什么样"。每个字段取什么值见 `schema.md`；版本/按钮组合决策见 `SKILL.md` 决策树。
> 所有常量值已随字段写在 `schema.md` 的「来源」列，此处不重复。

## 1 标题

| 场景 | 格式 | 例 |
| - | - | - |
| detail seo.title | `<banner.title>-华为云`（含子品牌可用 `_华为云`） | `快速搭建Dify-LLM应用开发平台-华为云` |
| deployment seo.title 单版本 | 复用 detail | `快速部署幻兽帕鲁专用服务器-华为云` |
| deployment seo.title 多版本 | `<版本>-华为云` | `LiteLLM统一的AI管理网关-CCE高可用版_华为云` |
| mainContent.title | `【部署教程】<方案名>`，多版本加 `【版本】` | `【部署教程】快速搭建Dify-LLM应用开发平台【社区单机版】` |

## 2 数字与单位

| 项 | 规则 | 例 |
| - | - | - |
| 价格 | `￥` + 数值；整数可省小数；区间用 `~` | `￥5.00`、`￥1`、`￥14.00~￥16.00` |
| 美元（国际站） | `$` + 数值 | `$0.8` |
| 无价格 | `""`；不写"免费"/"0" | `""` |
| 时长 | `部署时长：<整数>分钟`；"请耐心等待 5~10 分钟"取上限 | `部署时长：10分钟` |
| 无时长 | `""`；不按经验补 5/10/20 分钟 | `""` |

## 3 列表与分隔

- `targetAudience`：` | `（前后各一空格），2–3 项。
- `keywords`：英文逗号分隔，逗号后不留空格，3–6 项。
- `items[].title`：产品名，结尾全角冒号 `：`。
- `breadcrumbs` 恒 3 项；`navigation.items` 恒 2 项。

## 4 按钮

| 字段 | 取值 |
| - | - |
| text | `开始部署` / `快速部署` / `免费试用` / `部署指南` / `查看详情` / `立即部署` |
| type | 每页恰 1 个 `primary`，其余 `secondary` |
| buttonMode | 默认 `link`；仅多版本的"开始部署"用 `dropdown`（≥2 个 dropdownItems） |
| target | 桌面 `_blank`；移动端主按钮 `_self` |
| 移动端 | 不放 dropdown，最多 2 个按钮 |
| extensions 按钮 | 恒为 `查看详情` + `_blank` |

## 5 URL

- 绝对 URL、`https://`、无空白；已编码的 `%2F` 保持原样。
- 允许域名：`*.huaweicloud.com`、`*.myhuaweicloud.com`、`*.hc-cdn.cn`（以校验脚本为准）。
- 官网与控制台不混用：`deployPage/finishPage` 用产品官网，`browserNewTab` 用控制台。
- 文档入口：`https://support.huaweicloud.com/<collection>/<doc>.html`。
- 详情页：`.../solution/implementations/<slug>.html`；部署页同路径加 `-deploy`。

## 6 HTML 片段白名单

- 允许标签：`p, br, ol, ul, li, strong, b, span, a, img, table, thead, tbody, tr, th, td, code, pre, h3, h4`。
- 允许属性：`style`（颜色/字号/对齐）、`href`、`target`、`rel`、`class`、`src`、`alt`、`width`、`height`。
- 必须闭合；禁止 `<script>`、`<iframe>`、`on*` 事件属性。

## 7 图片、图标与版式

- **架构图**：只取文档「方案架构」里的官方图片；`imageAlt` 默认 `""`；缺失留 `""`，不用图标/占位图替代。
- **产品图标**：统一查 `references/product-catalog.json`；查不到留 `""`，不复用相似产品图标。
- **产品名**：用目录里的规范名（如 `Flexus云服务器X实例`），不写 `Flexus X实例`。
- **详情页版式**：banner（1 屏）→ 场景卡（3）→ 优势卡（3）→ 扩展卡（3）→ 架构（tab + 图 + 资源 + 价格 + 时长 + 按钮）。
- **部署页版式**：标题区（title + 须知 + 费用/时长）→ 面包屑 → 左侧步骤 + 右侧正文 → 快捷键区。
- **文案长度**：卡片标题 ≤20 字；描述 1–2 句（≤60 字）；`items[].description` 1 句。

## 8 JSON 序列化

- UTF-8、2 空格缩进、`ensure_ascii=false`。
- 布尔用 `true/false`；空数组 `[]`、空对象 `{}`、空字符串 `""`；不要 `null`。
- 文件末尾无多余逗号、无注释、无 Markdown 围栏。
