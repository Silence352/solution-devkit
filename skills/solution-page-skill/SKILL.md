---
name: solution-page-skill
description: 把华为云解决方案的官方 Markdown 文档与两页 JSON 模板，转成可直接渲染的「方案详情页 detail.json」与「部署页 deployment.json」。固定字段↔来源映射、短字段词法、tab/step/card 结构规则与链接白名单；生成后可用自带校验脚本自检。Use when converting solution documents + page templates into detail/deployment page JSON (Huawei Cloud solution pages), or when you need field-level, evidence-grounded page generation instead of free-form copywriting.
---

# 方案页构建器.skill

> 英文名：`solution-page-skill`　版本：v1.1.0
> 由 `writing-dna-skill` 的六层蒸馏方法产出；生成原则与反模式见 `Page-DNA.md`。

## 使用语言

- 与用户对话用用户语言；产物字段值用**语料语言**（本项目为简体中文）。
- 字段名与枚举值（`primary`/`secondary`/`remoteHtml`…）保持英文，不翻译。

## 一、输入与输出

**输入（只读）**

1. 目录条目：一个 solution 对象（`title`、`detailUrl`、`deployments[]`、`documentation.collection/chapters[]`）
2. `documents/<collection>/*.md`：方案概述、资源与成本规划、实现/部署、开始使用、卸载
3. 本 skill 的 `templates/*.json`、`references/product-catalog.json`
4. 项目根 `projects/<方案英文名>/obs-links.md`：PR 合入后记录的生产 OBS 模板与 userdata 链接，按站点与上线目标分节。部署页 `actionUrl` 的 `templateUrl` 参数必须使用其中已确认的链接，链接未确认时按 MISSING 处理留待补充，不编造

**输出（可直接导入页面模板快速编辑器）**

顶层包装与编辑器导出格式完全一致，恰好四键：`{schemaVersion, pageType, pageUrl, content}`，其中 `schemaVersion` 是数字 `1`。抓取日期、目录地址、关联部署页等溯源信息写 `trace.md`，不进 JSON。编辑器导入硬门禁清单见 `references/editor-json-format.md`，校验器已全部实现为 ERROR 级。

```
<站点目录>/pages/<solution-id>/detail.json            # 必有，中国站写入 china/pages/，国际站写入 intl/pages/
<站点目录>/pages/<solution-id>/deployment/<slug>.json # 每个部署变体一份
<站点目录>/pages/<solution-id>/trace.md               # 字段来源与 MISSING 说明（不属于页面 JSON）
```

判据：每个短字段能指回来源；每条长文案能在文档中找到依据；结构合法；URL 不编造。

## 二、生成流程

### Step 0 建 facts 清单（必做）

通读该方案**全部**文档，把下列事实写进 `trace.md`：

```
solution.title / detailUrl / 部署变体列表
应用场景：小标题 + 一句话
方案架构：资源条目（产品名 + 用途 + 数量）
方案优势：小标题 + 一句解释
价格：按需 1 小时合计 / 各变体价格
时长："部署时长"或"请耐心等待 N 分钟"
入口：购买页/一键部署 URL、文档集入口
章节：标题 + URL + 本地 markdown 路径
```

**facts 里没有的，页面里不许出现。** 找不到就标 `MISSING` 并留空。

### Step 1 生成 `detail.json`

固定顺序：`seo → navigation → banner → cards{scene,advantages,extensions} → architecture{tabs[]}`。
字段表与来源见 `references/schema.md`，格式与常量见 `references/style.md`。

### Step 2 生成 `deployment.json`

固定顺序：`seo → mainContent → navbar → sidebar.steps → mobile → shortcuts`。

- 先对齐 `tabs[].button.link` ↔ `deployments[].url`，再逐页生成。
- 步骤标题/顺序/URL 以目录条目的 `manualDocuments` 为准，正文来自对应 `documents/*.md`。
- 免费试用页用「开始使用 / 功能体验 / 结束试用」，不套一键部署五步。

### Step 3 自检与交付

```bash
python3 scripts/validate_output.py \
  --detail <out>/<id>/detail.json \
  --deployment "<out>/<id>/deployment/*.json" \
  --catalog references/product-catalog.json
```

有目录条目时追加对齐检查：`--index index.json --solution-id <id>`。
`ERROR` 必须修，最多自动修复 2 轮；`WARN` 逐条确认后可在交付说明中保留。

交付：两份 JSON（UTF-8、2 空格缩进、`ensure_ascii=false`）+ `trace.md` + 3 行说明（用了哪些文档 / 哪些字段留空 / 校验结果）。

## 三、硬约束（违反即不合格）

1. **不编造**：产品名、价格、时长、URL、图标、版本名必须有输入依据；缺就留 `""`。
   模板与示例里的 `$0.8`、`￥0.8`、`部署时长：10分钟` 是结构占位，必须替换或留空，不能当默认值。
2. **不跨方案搬运**：只用本方案的文档与目录条目；其他方案的内容不能复制进来。
3. **缺证据就降级**：`description` 可 `""`；`items` 可少不可造；`extensions` 可为 `[]`。
4. **结构先于文采**：键、类型、条目数、tab↔部署页对应关系，错一个就不可用。
5. **不改契约、不输出脏数据**：不新增字段、不改枚举；输出必须是可 `json.load` 的纯 JSON。
6. **可导入编辑器**：顶层恰好四键且 `schemaVersion` 为数字 `1`；`pageUrl` 非 RFS 链接；全文无敏感键名；SEO 标题带品牌后缀、关键词英文逗号分隔；banner 每组最多 2 个按钮；部署页恰好 5 步。违反任一项，编辑器直接拒绝导入。

## 四、决策树

```
部署变体数 = 1 ?
├─ 是 → 1 个 tab，省略 tabTitle；banner：开始部署(primary,link) + 部署指南(secondary)
└─ 否 → 每变体 1 个 tab，必须带 tabTitle；banner：开始部署(primary,dropdown)
         dropdownItems = 各变体部署页；存在免费试用时首个按钮改 免费试用(primary)

有可一键部署页？
├─ 有 → detail + 每个变体一份 deployment.json；tab.button.link 指向对应部署页
└─ 无 → 只产 detail.json；tab.button 指向文档中的购买/入口 URL，缺失则回指详情页
        （不编造 console 链接，也不虚构 deployment 文件）

文档出现"免费试用/开发者空间"？
├─ 是 → 部署页切试用模式（开始使用/功能体验/结束试用）
└─ 否 → 标准五步：方案概览 / 资源与成本规划 / 快速部署（或一键部署）/ 开始使用 / 快速卸载

文档缺某章节？
└─ 步骤仍按 manualDocuments 保留，markdownContent 留 ""，不补造章节
```

移动端 `buttonsMb`：去掉 dropdown，最多 2 个按钮，主按钮 `target="_self"`。

## 五、规则索引

| 想知道 | 看 |
| - | - |
| 每个字段的类型、来源、缺失处理 | `references/schema.md` |
| 标题/价格/时长/URL/常量/HTML 白名单/图标/版式 | `references/style.md` |
| 产品官网、控制台、图标 | `references/product-catalog.json` |
| 为什么这样定规则、常见反模式 | `Page-DNA.md` |
| 一个完整可校验的产物 | `examples/aims-aislt/` |

## 六、维护

- 站点模板改版：先按同样的 L1–L6 流程重新蒸馏，再改 `schema.md` / `style.md`，不要只改结论。
- 产品目录重建：`python3 scripts/build_product_catalog.py --corpus <snapshot-dir> --out references/product-catalog.json`
- 不要用已有成品页的文案填空；只允许参考其结构。
</content>