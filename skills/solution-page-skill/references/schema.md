# 字段契约与来源（schema）

> 一个字段一行：**类型 / 来源 / 缺失处理**。格式、常量、HTML 与图标规则见 `style.md`。
> 来源优先级：目录条目 > 文档 > 模板常量 > 产品目录。禁止使用已有成品页的文案。

## 0 类型定义

```
Button = { text, link, target, type: "primary"|"secondary",
           buttonMode: "link"|"dropdown", dropdownItems?: [{text,link,target}] }
Card   = { title, description?, buttons?: Button[] }
Tab    = { tabTitle?, image, imageAlt?, descriptionTitle, description?,
           items: [{title, description?}], price, priceDescription?, duration,
           button: {text,link}, visibleButtons?: [{text,link,target}] }
Step   = { title, sourceType:"remoteHtml"|"markdown", htmlUrl, cssUrl, markdownContent }
Item   = { text, url, icon }
```

## 1 两页共有：顶层包装

与页面模板快速编辑器 v1.3 的导出格式完全一致，**恰好四键**，多一个少一个都会被校验器拒：

| 字段 | 类型 | 来源 | 缺失处理 |
| - | - | - | - |
| schemaVersion | 数字 `1`（不是字符串，编辑器严格类型比较） | 常量 | — |
| pageType | `"detail"` / `"deployment"` | 常量 | — |
| pageUrl | string | 目录 `detailUrl` / `deployments[].url`；必须合法 http/https 页面地址，不得是 RFS 部署链接 | 文档"原文"URL |
| content | object | 见下 | — |

抓取日期、目录地址、关联部署页等溯源信息不进 JSON，写入 `trace.md`。产物可直接粘贴进编辑器「JSON 导入 / 导出」或整文件导入；编辑器导入硬门禁见 `editor-json-format.md`。

## 2 `detail.content`

### 2.1 seo / navigation

| 字段 | 类型 | 来源 | 缺失处理 |
| - | - | - | - |
| seo.title | string | `banner.title` | 目录 title |
| seo.keywords | string | 文档产品名/技术名/场景名，3–6 个 | `""` |
| seo.description | string | 文档「应用场景」首段，≤80 字 | `""` |
| navigation.title | string | 常量 `解决方案实践` | 常量 |
| navigation.items | 恒 2 项 | 第 1 项 `name=banner.title`、`url=""`、`isBlank=false`；第 2 项空占位 | 恒存在 |

### 2.2 banner

| 字段 | 类型 | 来源 | 缺失处理 |
| - | - | - | - |
| banner.title | string | 目录 title / 文档标题 | — |
| banner.titleMb | string | = title | = title |
| banner.description | string | 文档「应用场景」首段，2–3 句 | `""` |
| banner.descriptionMb | string | 压缩到 ≤60 字 | = description |
| banner.targetAudience | string | 文档中的角色/场景，`A \| B \| C`，≤3 项 | `""` |
| banner.buttons | Button[] | 决策树；部署页与文档入口 | 至少 1 个 primary |
| banner.buttonsMb | Button[] | buttons 子集，无 dropdown，主按钮 `_self` | = buttons 精简 |

### 2.3 cards

| 字段 | 类型 | 来源 | 缺失处理 |
| - | - | - | - |
| cards.scene | Card[]（2–4，默认 3） | 文档「应用场景」小标题 + 首句 | 少而精，不造 |
| cards.advantages | Card[]（3–4） | 文档「方案优势」小标题 + 说明句 | 少而精，不造 |
| cards.extensions | Card[]（0 或 3） | 其他方案的真实标题 + `detailUrl` +「查看详情」 | `[]` |

### 2.4 architecture

| 字段 | 类型 | 来源 | 缺失处理 |
| - | - | - | - |
| architecture.title | string | 常量 `架构与部署` | 常量 |
| tabs[].tabTitle | string | 部署变体名 | 单版本**省略**；多版本必填 |
| tabs[].image | string | 文档「方案架构」官方图 URL | `""`（不换图） |
| tabs[].descriptionTitle | string | 常量 `部署描述` | 常量 |
| tabs[].description | string | 文档架构引言；末尾加"本方案的架构包括以下基础设施和云服务：" | `""` |
| tabs[].items[].title | string | 文档「该解决方案将会部署如下资源」条目 | 少而精，以 `：` 结尾 |
| tabs[].items[].description | string | 条目中的 `用于…/提供…` 从句 | 省略键 |
| tabs[].price | string | 文档成本表「合计」（按需 1 小时） | `""` |
| tabs[].duration | string | 文档"部署时长"；或"请耐心等待 5~10 分钟"取上限 | `""`（不按经验补） |
| tabs[].button | `{text:"开始部署", link}` | 对应部署页 URL；无部署页时用购买/入口 URL | 回指详情页 |
| tabs[].visibleButtons | Button[] | 部署页 + 文档入口，2 项 | 省略 |

## 3 `deployment.content`

### 3.1 seo / mainContent

| 字段 | 类型 | 来源 | 缺失处理 |
| - | - | - | - |
| seo.title | string | 单版本复用 detail title；多版本 `<版本>-华为云` | 由 mainContent.title 推导 |
| seo.keywords | string | detail 的 keywords + 版本词 | `""` |
| seo.description | string | 文档「快速部署」首段，一句话 | `""` |
| mainContent.title | string | `【部署教程】` + banner.title；多版本加 `【版本】` | 方案名 |
| mainContent.noticeHtml | HTML string | 文档「部署须知/前置条件」 | `""` |
| mainContent.estimateHtml | HTML string | 文档价格 + 时长 + 免责声明 | `""` |
| mainContent.actionUrl | string | 文档「一键部署」中的购买/控制台 URL | 部署页 URL |
| mainContent.launchTitle | string | 方案名（可含版本） | = banner.title |

### 3.2 navbar / sidebar / mobile

| 字段 | 类型 | 来源 | 缺失处理 |
| - | - | - | - |
| navbar.breadcrumbs | 恒 3 项 | ①解决方案实践+directoryUrl ②方案名+detailUrl ③在线部署/免费试用+本页 URL | — |
| navbar.rightAction | `{text:"退出操作模式", url}` | 常量 + detailUrl | 常量 |
| sidebar.title | string | 常量 `操作手册` | 常量 |
| sidebar.steps | Step[] | 目录 `manualDocuments`（标题/顺序/URL 完全一致） | 不增删 |
| steps[].markdownContent | string | 对应 `documents/*.md` 正文（去"原文/更新时间"头） | `""`（文档缺失时） |
| steps[].cssUrl | string | 与本页其它 step 相同的站点 CSS | 模板值 |
| sidebar.prevText/nextText/tocButtonText/tocTitle | string | `上一步`/`下一步`/`目录`/`目录` | 常量 |
| sidebar.showToc | boolean | `true` | 常量 |
| sidebar.applicationTitle | string | `""` | 常量 |
| mobile.breadcrumb | `{text, url}` | 方案名 + detailUrl | — |
| mobile.linkUrl | string | detailUrl | — |

### 3.3 shortcuts

三组键恒为 `deployPage` / `finishPage` / `browserNewTab`；`items` 与 architecture 资源同源、按出现顺序。

| 字段 | 类型 | 来源 | 缺失处理 |
| - | - | - | - |
| deployPage.title | string | 常量 `包含云产品资源` | 常量 |
| finishPage.description | string | 常量 `本次部署包含云服务产品资源` | 常量 |
| browserNewTab.title | string | 常量 `相关云服务产品控制台快速入口` | 常量 |
| items[].text | string | architecture.items[].title 去 `：`，用产品目录规范名 | 文档资源清单 |
| items[].url | string | 产品目录 `web`（前两组）/ `console`（browserNewTab） | 文档产品链接 → `""` |
| items[].icon | string | 产品目录 `icon` | `""` |
| items 数量 | array | 与资源清单一致；`deployPage` 可比后两组少（如 VPC/安全组） | — |

## 4 必须先建立的四条对齐链

1. `tabs[i].button.link == deployments[j].url`
2. `steps[].title/htmlUrl == manualDocuments[].title/url`（顺序一致）
3. `shortcuts.items[].text == tab.items[].title` 去尾部 `：`
4. `detail.seo.title == banner.title + "-华为云"`；`deployment.breadcrumbs[1].text == banner.title`

任一链对不上，先修输入解析，不要直接生成。
</content>