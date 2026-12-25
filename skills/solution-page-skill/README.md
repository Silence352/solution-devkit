# 方案页构建器.skill（v1.1.0）

> 英文名：`solution-page-skill`
> 把华为云解决方案的 Markdown 文档 + 两页 JSON 模板，转成可直接渲染的详情页与部署页。
> 由 `writing-dna-skill` 的六层蒸馏方法产出。

## 目录

```
solution-page-skill/
├── SKILL.md                     # 入口：输入输出、流程、硬约束、决策树
├── Page-DNA.md                  # 三条原则 + 反模式 + 证据摘要
├── references/
│   ├── schema.md                # 字段契约与来源（类型/取值/缺失处理）
│   ├── style.md                 # 标题/数字/URL/HTML/图片/版式
│   └── product-catalog.json     # 产品名 → 官网/控制台/图标
├── templates/                   # 两份页面模板（只有结构，无示例数字）
├── examples/aims-aislt/         # 完整示例：detail + deployment + trace
├── scripts/
│   ├── validate_output.py       # 产物校验（ERROR/WARN）
│   └── build_product_catalog.py # 产品目录重建（维护用）
└── agents/openai.yaml
```

## 安装与调用

把整个目录放进 Agent 的 skills 目录（如 `.opencode/skills/`、`~/.claude/skills/`）：

- Codex / 兼容 `$skill` 的引擎：`$solution-page-skill`
- 其他引擎：在 prompt 中写明"使用已安装的 solution-page-skill，先读 SKILL.md"

## 使用

1. 提供：一个 solution 目录条目 + 该方案的 `documents/<collection>/*.md`。
2. 按 `SKILL.md` 的 Step 0–3 执行，产物为 `detail.json`、`deployment/*.json`、`trace.md`。
3. 用 `SKILL.md` Step 3 的命令自检；`examples/aims-aislt/` 是可直接对照的完整产物。

## 适用与不适用

| 适用 | 不适用 |
| - | - |
| 有官方 Markdown 文档 + 两页模板 | 只有截图/PDF，无结构化文档 |
| 需要站点原生字段、结构、链接与措辞 | 需要创意文案/营销改写（本 skill 禁止新增事实） |
| 需要每条文案可溯源 | 站点模板已大改（先重跑 DNA 蒸馏再改规则） |

已有成品页只能参考**结构**，文案与取值一律回到本次文档。

## 维护

- 产品目录重建：`python3 scripts/build_product_catalog.py --corpus <snapshot-dir> --out references/product-catalog.json`
- 模板改版：先重跑 L1–L6 蒸馏，再更新 `Page-DNA.md` / `schema.md` / `style.md`。
