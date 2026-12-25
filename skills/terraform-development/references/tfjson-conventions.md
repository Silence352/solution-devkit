# Terraform JSON 交付规范

本规范基于 2026-12-04 采集的华为云 SAC 公开生产模板归档提炼,632 份去重模板中 `.tf.json` 568 份。**本 Skill 交付格式为 HCL `.tf`**——发布管线 CI 的 directory-structure 规则要求每个站点目录至少含一个 `.tf`,terraform-policy 检查器不识别 `.tf.json`,JSON 形态会被 CI 拒绝;归档中的 `.tf.json` 是发布管线转换后的产物。本规范保留下列内容:JSON 表达式与转义规则(核对已发布模板时仍需要)、Provider 生产合同(两种格式通用)、区域端点表、语言规范、官方笔误黑名单。HCL 交付的表达式直接用原生语法,`${...}` 包裹规则仅适用于 JSON 形态。

## 文件与块结构

- 文件名:`<方案简称>.tf`(中国站)与 `<方案简称>_intl.tf`(国际站),测试版加 `-test` 后缀。站点目录已表达区域归属,文件名不重复方案全名与区域标识;每个站点目录至少含一个 `.tf`(CI 硬性要求)。
- 顶层键按习惯顺序:`terraform`、`provider`、`variable`、`data`、`local` 如有、`resource`、`output`。
- HCL 的 `#` 注释仅用于必要的结构性说明(资源用途、双版本差异标记),不写冗余注释;user_data 内仅保留 `#!/bin/bash` 解释器声明。JSON 形态天然无注释。资源用途、站点差异等说明写入 `architecture.md` 或交付说明。
- 表达式一律写成字符串,用 `${...}` 包裹。HCL 中的一个反斜杠在 JSON 字符串中写成 `\\`,校验正则尤其注意:
  - HCL 正则 `\d` → JSON 字符串 `\\d`;
  - 归档样例:`"condition": "${length(regexall(\"^[a-z][a-z0-9-]{2,62}[a-z0-9]$\",var.solution_name))>0}"`。

## required_providers

`source` 固定为 `huawei.com/provider/huaweicloud`。`version` 新交付统一用 `>=` 下限约束,如 `">=1.73.1"`——与 PR 目标仓库 solution-as-code-internal 的惯例一致,RFS 在约束范围内选择其支持的版本;版本下限按目标站点 RFS 版本表核实,取实际使用的资源和字段所需。正式版与测试版使用同一约束。

## Provider 块

归档中 519/568 份 `.tf.json` 使用同一形态,最新模板未变。新交付按此编写:

```json
"provider": {
  "huaweicloud": {
    "cloud": "myhuaweicloud.com",
    "auth_url": "https://iam.<区域代码>.myhuaweicloud.com/v3",
    "region": "<区域代码>",
    "insecure": true,
    "endpoints": {
      "iam": "iam.<区域代码>.myhuaweicloud.com",
      "dns": "dns.<区域代码>.myhuaweicloud.com"
    }
  }
}
```

- **国际站额外必须** `"bss": "bss-intl.myhuaweicloud.com"`——计费接口走国际站端点,归档 132 份国际站模板一致。中国站模板不设置 `bss`。
- `insecure: true` 是 SAC 平台部署合同的组成部分,不要"修复"掉;本机用公共 Provider 做字段校验时另行配置。
- 严禁照抄归档中已发现的官方笔误,见下。

### 区域端点表

共 14 个区域,均有公开部署证据。

| 区域代码 | 站点 | iam / dns endpoint |
|---|---|---|
| cn-north-4 | 中国站 | iam/dns.cn-north-4.myhuaweicloud.com |
| cn-east-3 | 中国站 | iam/dns.cn-east-3.myhuaweicloud.com |
| cn-south-1 | 中国站 | iam/dns.cn-south-1.myhuaweicloud.com |
| cn-southwest-2 | 中国站 | iam/dns.cn-southwest-2.myhuaweicloud.com |
| ap-southeast-1 | 双方均有交付 | iam/dns.ap-southeast-1.myhuaweicloud.com |
| ap-southeast-2 | 国际站 | iam/dns.ap-southeast-2.myhuaweicloud.com |
| ap-southeast-3 | 双方均有交付 | iam/dns.ap-southeast-3.myhuaweicloud.com |
| af-north-1 | 国际站 | iam/dns.af-north-1.myhuaweicloud.com |
| af-south-1 | 国际站 | iam/dns.af-south-1.myhuaweicloud.com |
| la-north-2 | 国际站 | iam/dns.la-north-2.myhuaweicloud.com |
| la-south-2 | 国际站 | iam/dns.la-south-2.myhuaweicloud.com |
| me-east-1 | 国际站 | iam/dns.me-east-1.myhuaweicloud.com |
| sa-brazil-1 | 国际站 | iam/dns.sa-brazil-1.myhuaweicloud.com |
| tr-west-1 | 国际站 | iam/dns.tr-west-1.myhuaweicloud.com |

`endpoints` 键名固定为小写服务名,如 `iam`、`dns`、`bss`;归档中个别模板含 `workspace` 键,仅在其服务确实部署时使用。

### 归档中已发现的官方笔误

禁止照抄。

- `bss-inti.myhuaweicloud.com`,2 份——正确为 `bss-intl`。
- `dns.ame-east-1.myhuaweicloud.com`,1 份 me-east-1 模板——正确为 `dns.me-east-1`。

`scripts/check_template.py` 会拒绝这两类错误。

## 站点语言

- **中国站**:中文交付。变量 description、输出名称与值均用中文,文档链接用 `support.huaweicloud.com/` 中国站路径。
- **国际站中文版为默认**:面向中文用户的国际站交付默认使用中文。变量 description、输出名称如 `验证MongoDB` 与值均用中文,华为云文档链接用 `/intl/zh-cn/` 路径。Provider 块与国际站英文版完全一致,含 `bss-intl`。
- **国际站英文版**:仅当用户或方案页明确要求英文交付时才提供。description 与输出用英文如 `Verifying_MongoDB`,文档链接用 `/intl/en-us/` 路径。
- 两版仅语言不同:资源、参数、默认值、校验、Provider 块完全一致,不存在结构差异。官方双版对照样例:中文版 `examples/mongodb-intl.tf` 与英文版 `examples/mongodb-intl-en.tf`。
- description 单行,内容包含取值范围、格式或枚举,并以 `Default: <默认值>.` / `默认为<默认值>。` 收尾。

## 与 HCL 的差异备忘

- HCL 的 `validation {}` 块在 JSON 中是 `validation` 对象,键 `condition` 含 `${}`,与 `error_message` 并列。
- `nullable`、`sensitive` 写 `false`/`true` 小写布尔。
- 数字变量既可以 `number` 类型,也可以因页面合同需要写成 `string`——归档中两种都存在,如 system_disk_size。优先 `number`;当页面合同要求逐字符校验时,校验表达式用 `length(regexall(...)) > 0` 对值做字符串匹配,此时归档的官方写法是对 `number` 变量直接 regexall——按项目已验证的页面合同执行。
