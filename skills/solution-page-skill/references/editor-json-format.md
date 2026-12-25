# 方案实践页 JSON 格式

本文档是页面业务 JSON 格式的完整参考，内容提炼自页面模板快速编辑器 v1.3 的导入导出行为（详情页与部署页分别由 `json-schema.js` 和 `deployment-json.js` 解析，导出及关联页同步由 `page-tools.js` 处理）。若编辑器行为更新，以最新验证结果同步更新本文档，不依赖外部代码目录。

## 导入硬门禁（违反任意一条，编辑器拒绝导入）

本 Skill 产物的顶层包装必须与编辑器导出格式完全一致，DevKit 校验器 `scripts/validate_output.py` 已把下列规则全部实现为 ERROR 级门禁：

1. 顶层包装恰好四键 `{schemaVersion, pageType, pageUrl, content}`，多出的键会被拒；`schemaVersion` 必须是数字 `1`，字符串 `"1"` 被严格类型比较拒绝。
2. `pageUrl` 必须是合法 http/https 页面地址：不带账号密码、域名含点、不得是 RFS 部署链接（含 `/rf/` 或 `/console/stack/stackCreate`）。
3. 全文任意层级禁止敏感键名 `pageid`、`cookie`、`token`、`password`、`authorization`（不区分大小写）。
4. SEO 标题必须以 `-华为云`、`_华为云`、`-HUAWEI CLOUD` 或 `_HUAWEI CLOUD` 结尾；国际站外文页面标题不得含中文字符；SEO 关键词与描述非空，关键词用英文逗号分隔、每项首尾无空格且仅含文字、数字与词内空格。
5. `banner.buttons` 与 `buttonsMb` 每组最多 2 个按钮；`buttonMode` 非 `dropdown` 的按钮必须填写 `link`。
6. 部署页 `sidebar.steps` 一旦提供必须恰好 5 步；每步 `sourceType` 只能是 `remoteHtml` 或 `markdown`，`remoteHtml` 步骤必须有 http/https 的 `htmlUrl`，`cssUrl` 若填必须是 http/https。
7. `shortcuts` 各组 `items[].url` 必须是 http/https 地址或以单斜杠开头的站内路径。

## 详情页

业务 JSON 顶层包含以下内容。按已确认的页面资料提供需要更新的字段。

| 字段 | 内容 |
| --- | --- |
| `seo` | `title`、`keywords`、`description` |
| `navigation` | 导航标题及 `items[]`，每项可包含 `name`、`url`、`isBlank` |
| `banner` | PC 与移动端标题、描述、适用客户及按钮。 `buttons` 和 `buttonsMb` 各最多两个按钮 |
| `cards` | `scene`、`advantages`、`extensions` 分别对应应用场景、方案优势和解决方案拓展，按通用模板每组最多三张 |
| `architecture` | `title`、`subtitle` 和 `tabs[]`。每个 Tab 可独立填写 `tabTitle`、`image`、`imageAlt`、`descriptionTitle`、`description`、步骤 `items[]`、`price`、`priceDescription`、`duration` 和 `button` |

详情页使用 `architecture.tabs[]` 表达单个或多个架构。导入器也兼容旧版平铺的单 Tab 格式。下面是仅更新 Banner 标题和架构描述的示例。

```json
{
  "banner": { "title": "示例方案" },
  "architecture": {
    "tabs": [
      { "tabTitle": "单机部署", "description": "在云服务器上部署应用。" }
    ]
  }
}
```

## 部署页

| 字段 | 内容 |
| --- | --- |
| `seo` | `title`、`keywords`、`description` |
| `mainContent` | `title`、部署跳转地址 `actionUrl`、页签标题 `launchTitle`。导出可含 `noticeHtml` 和 `estimateHtml`，导入时扩展会忽略这两个只读字段 |
| `navbar` | 桌面面包屑 `breadcrumbs[]` 和退出入口 `rightAction` |
| `sidebar` | 导航标题、应用标题、五个步骤 `steps[]`、翻页文案和目录设置 |
| `mobile` | 移动端面包屑 `breadcrumb` 和复制链接 `linkUrl` |
| `shortcuts` | `deployPage`、`finishPage`、`browserNewTab` 三组快捷入口。部署完成页使用 `description`，另外两组使用 `title`。每组产品项包含 `icon`、`text`、`url` |

导入 JSON 一旦提供 `sidebar.steps`，该数组须恰好包含五项。每项可用 `sourceType: "markdown"` 配合 `markdownContent`，或用 `sourceType: "remoteHtml"` 配合 HTTP(S) 的 `htmlUrl` 和可选 `cssUrl`。以下示例用 Markdown 表达五步。

```json
{
  "mainContent": { "launchTitle": "示例方案" },
  "sidebar": {
    "steps": [
      { "title": "方案概述", "sourceType": "markdown", "markdownContent": "介绍方案用途。" },
      { "title": "部署准备", "sourceType": "markdown", "markdownContent": "核对资源和成本。" },
      { "title": "快速部署", "sourceType": "markdown", "markdownContent": "填写部署参数。" },
      { "title": "开始使用", "sourceType": "markdown", "markdownContent": "访问应用入口。" },
      { "title": "快速卸载", "sourceType": "markdown", "markdownContent": "按方案说明清理资源。" }
    ]
  }
}
```

## 导入、导出与同步

- **导入**。读取目标页面后，在「JSON 导入 / 导出」中导入对应页面的业务 JSON。校验通过后内容进入表单，检查后点「保存草稿」。未提供的字段保留现值。快捷入口组一旦提供 `items`，就会整组替换，`[]` 会清空该组。
- **导出**。「导出当前内容 JSON」生成 `{ schemaVersion, pageType, pageUrl, content }`。v1.3 的 `schemaVersion` 为**数字** `1`，`pageType` 为 `detail` 或 `deployment`，`pageUrl` 为实际页面访问地址，`content` 为该页的业务 JSON。导出文件可以重新导入同类页面。本 Skill 产物直接采用该四键导出格式，抓取日期等溯源信息放 `trace.md`，不进 JSON。
- **关联页同步**。使用另一类页面的 v1.3 导出文件，在「从关联页面 JSON 同步」中预览并勾选要同步的方案名称和关联链接，再保存草稿。

两类 JSON 均使用 UTF-8。填写 SEO 时，中文页面标题使用 `-华为云` 或 `_华为云` 后缀，关键词用英文逗号分隔且每项首尾无空格，描述填写实际页面摘要。地址、图片、费用和部署时长按当前项目核实，凭据和编辑器内部 `pageId` 留在各自的配置环境。
