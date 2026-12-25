# 价格查询约定

## 输入与站点

`query_prices.py` 至少需要 `--product` 和 `--region`，可选参数包括 `--resource-spec-code`、`--site intl|china`、`--language` 和 `--timeout`，超时时间默认 20 秒。

`intl` 请求国际站价格计算器，默认语言为 `en-us`，返回 USD。中文项目可显式使用 `--language zh-cn`。`china` 请求中国站价格计算器，默认语言为 `zh-cn`，返回 CNY。脚本通过 HTTPS 获取 JSON，不需要华为云凭据。

区域显示名使用以下命令解析：

```text
python3 skills/query-huawei-cloud-prices/scripts/find_region_id_by_name.py --site intl --language en-us --region-name Singapore
```

解析器支持精确 Region ID、精确显示名和唯一模糊匹配。`--language` 需与输入显示名一致，例如英文显示名使用 `en-us`，中文显示名使用 `zh-cn`。多个候选项会返回 `ambiguous_region`，此时需要使用更具体的名称或直接提供 Region ID。产品选择支持精确 `urlPath`、精确产品名和精确别名。出现 `ambiguous_product` 时应选择返回的 `urlPath`。

## 查询命令

```text
python3 skills/query-huawei-cloud-prices/scripts/query_prices.py \
  --site intl \
  --language zh-cn \
  --product ecs \
  --region ap-southeast-1 \
  --resource-spec-code s3.large.2 \
  --timeout 20
```

ECS 未带后缀的规格，例如 `s3.large.2`，会规范化为 `s3.large.2.linux`。需要 Windows 或 BYOL 时显式传入 `.windows` 或 `.byol`。只有在需要完整规格列表时才省略 `--resource-spec-code`。

## 响应结构

成功响应是 JSON 对象，示例：

```json
{
  "product": "Elastic Cloud Server",
  "region": "ap-southeast-1",
  "site": "intl",
  "currency": "USD",
  "specifications": [
    {
      "resourceSpecCode": "s3.large.2.linux",
      "productSpecSysDesc": "...",
      "prices": [
        {"billingMode": "on-demand", "amount": 0, "measureUnit": "hour"},
        {"billingMode": "monthly", "tiers": [{"amount": 0, "unit": "month"}]}
      ]
    }
  ]
}
```

读取每个 `productSpecSysDesc` 和 `prices` 条目。脚本会将 `ONDEMAND`、`MONTHLY`、`YEARLY` 映射为可读计费方式，并保留 `beginValue`、`endValue`、`measureUnitStep`、`beginUnit`、`endUnit` 等阶梯字段。未知字段按原值保留，不做推断。

## 证据和报告

记录查询日期、站点、Region ID、原始产品查询值、解析后的产品、规格编码、币种、计费方式、单位、用量因子、阶梯边界、金额和源命令。报告统一注明“参考报价，最终以账单为准”。中国站 CNY 与国际站 USD 不得混合，价格证据不能当作发票、配额确认、RFS 验证或业务验收结果。

## 错误处理

以下错误需要根据返回信息修正输入或向用户确认：`invalid_region`、`invalid_site`、`invalid_language`、`product_not_found`、`ambiguous_product`、`region_not_supported`、`spec_not_found`、`invalid_menu`、`invalid_product_response`、`http_error`、`network_error`、`invalid_json` 和 `invalid_response`。脚本不会自动重试，也不会静默替换 Region、产品、币种或计费方式。
