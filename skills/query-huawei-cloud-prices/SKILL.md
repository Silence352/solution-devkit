---
name: query-huawei-cloud-prices
description: 查询华为云实时产品价格、区域报价、资源规格和按需或包周期计费信息，用于架构成本规划和指导手册价格表。
---

# 华为云价格查询

## 用途

使用华为云价格计算器查询当前参考报价。该 Skill 支持中国站和国际站，只读访问，不创建资源，不替代 RFS、Terraform Provider 或配额核验。

## 使用条件

当架构文档或用户要求提供具体计费金额时使用。查询前需要明确产品、站点、Region、资源规格和计费方式。缺少这些信息时，只补问影响报价的内容，不从城市名推断 Region ID，也不从历史模板推测规格。

## 查询规则

- 中国站使用 `--site china`，语言默认为 `zh-cn`，金额以 CNY 返回。
- 国际站使用 `--site intl`，金额以 USD 返回。为中文项目文档查询时追加 `--language zh-cn`，将产品名称按中文返回。
- 先使用区域解析脚本将显示名解析为 Region ID，再查询产品。解析语言应与输入的 Region 显示名一致，例如英文名 `Singapore` 使用 `--language en-us`，中文名使用 `--language zh-cn`。产品选择优先使用精确 `urlPath` 或唯一别名。出现 `product_not_found` 或 `ambiguous_product` 时停止推测，改用更具体的产品标识。
- 产品未列出目标 Region 时返回 `region_not_supported`，不能替换为其他 Region。向用户确认后再查询。
- 已知 ECS 规格使用 `--resource-spec-code`。未带镜像后缀的 ECS 规格会按 `.linux` 处理，需要 Windows 或 BYOL 时显式传入后缀。
- 保留 API 返回的币种、计费方式、单位、用量因子、阶梯边界、金额、规格编码和产品描述。不能估算缺失阶梯、擅自换算币种或合并不同计费方式。
- 报价必须标注查询日期、站点、Region、产品、规格和计费方式，并注明“参考报价，最终以账单为准”。
- 查询不需要华为云 AK/SK。不得将凭据、账号信息或真实密钥放入命令、日志、报告或 Git。

## 脚本

脚本位于本 Skill 的 `scripts/` 目录。从 DevKit 根目录执行以下命令；如果当前工作目录是方案项目目录，先定位 DevKit 根目录，并使用该目录下的脚本绝对路径调用，不假设方案项目内存在 `skills/` 目录：

```text
python3 skills/query-huawei-cloud-prices/scripts/find_region_id_by_name.py --site intl --language en-us --region-name Singapore
python3 skills/query-huawei-cloud-prices/scripts/query_prices.py --site intl --language zh-cn --product ecs --region ap-southeast-1 --resource-spec-code s3.large.2
```

中国站示例：

```text
python3 skills/query-huawei-cloud-prices/scripts/find_region_id_by_name.py --site china --region-name 北京四
python3 skills/query-huawei-cloud-prices/scripts/query_prices.py --site china --product ecs --region cn-north-4 --resource-spec-code s6.large.2
```

查询参数、响应字段、证据记录和错误处理见 [references/query-contract.md](references/query-contract.md)。

## 在指导手册中的使用

指导手册 Skill 生成“资源和成本规划”时，应读取架构文档中的已确认产品、Region、规格、计费模式和用量口径，并调用本 Skill 查询金额。架构文档没有提供必要规格或用量时，价格表保留“以华为云官网价格详情为准”或“待补充价格查询条件”，不得填入示例金额。

