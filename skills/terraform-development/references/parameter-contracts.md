# SAC 参数合同库

从 632 份官方生产模板归纳的高频变量合同。新模板声明变量时优先从本库取标准写法,再按方案实际调整;不在此列的业务参数按同样的结构自拟。JSON 片段可直接用于 `.tf.json`。

通用约定:所有变量显式 `type`,`nullable: false`,有页面即时校验的字段必须带 `validation`;错误信息国际站用统一措辞 `Invalid input. Please re-enter.`,中国站用 `输入无效,请重新输入。`,或写明具体范围。

## 1. 方案名前缀 solution_name / name

默认值取方案英文名或 `<方案英文名>-demo`,校验正则是官方最新统一合同:

```json
"solution_name": {
  "default": "intelligent-data-insight",
  "description": "Solution name: 4-64 characters, supports lowercase letters, numbers, and hyphens; must start with a lowercase letter and cannot end with a hyphen.Default:intelligent-data-insight.",
  "type": "string",
  "nullable": false,
  "validation": {
    "condition": "${length(regexall(\"^[a-z][a-z0-9-]{2,62}[a-z0-9]$\",var.solution_name))>0}",
    "error_message": "Invalid input. Please re-enter."
  }
}
```

资源名按 `<前缀>-<用途>` 拼接,如 `<前缀>-vpc`、`<前缀>-sg`、`<前缀>-ecs`、`<前缀>-ecs-eip`。

## 2. 实例规格 ecs_flavor

官方标准写法:默认 Flexus X 实例如 `x1.8u.16g`,正则同时覆盖 ECS 与 Flexus 两族:

```json
"condition": "${length(regexall(\"^([a-z][a-z0-9]{0,3}\\\\.)(x||[1-9][0-9]{0,1}x)large\\\\.[1-9][0-9]{0,1}$|^x1.([1-9]|1[0-6])u.([1-9][0-9]{0,1}|1[0-2][0-8])g$\",var.ecs_flavor))>0}"
```

方案只支持固定几档规格时改用 `contains([...], var.xxx)`,枚举值需逐区域核实在售。

## 3. 密码类 password

- `type: string`、`nullable: false`、`sensitive: true`、`default: ""`——全体官方模板的铁律,归档 633 个密码变量全部如此。
- 密码的使用方式:实例登录密码在 `admin_pass` 与 user_data 首行 chpasswd 两处引用同一变量,官方主流合同;业务密码作为安装脚本位置参数传入。一律 `${var.xxx}` 插值,禁止明文或拼进 URL。详见 resource-recipes.md 的 user_data 官方形态。
- 校验分两代:`.tf.json` 生产模板普遍**不带** validation,由页面平台侧控制;新一代 `.tf` 模板带 8-26 位三类字符正则。按项目页面合同执行:页面要求即时校验时加 validation,否则至少保持 sensitive + 空默认值。
- description 按官方 238 份主流句式照抄改值:密码类标配三个半句"创建完成后,请参考部署指南登录ECS控制台修改密码""密码不能包含用户名或用户名的逆序""管理员帐户为root";数据库密码的字符集与官方一致含特殊字符,不自造"仅字母数字"类限定(见下方 description 风格节官方整句)。

## 4. 磁盘与带宽 size

```json
"sqlbot_system_disk_size": {
  "default": 100,
  "description": "System disk size(GB). The disk type defaults to High I/O.Value range: 40-1,024. Disk shrinking is not supported. Default: 100",
  "type": "number",
  "nullable": false,
  "validation": {
    "condition": "${length(regexall(\"^([4-9][0-9]|[1-9][0-9]{2}|10[01][0-9]|102[0-4]|1024)$\",var.sqlbot_system_disk_size))>0}",
    "error_message": "Invalid input. Please re-enter."
  }
}
```

- EIP 带宽:1-300 Mbit/s,默认 300,按流量计费,正则 `^([1-9][0-9]{0,1}|[1-2][0-9]{2}|300)$`。
- 注意官方对 number 变量也用 regexall 做页面合同校验,这是页面直接表达式合同的一部分,不要替换成数值比较。

## 5. 计费三件套 charging_mode / charging_unit / charging_period

官方最高频参数组,275+263+251 处。涉及 ECS、EIP、EVS、RDS 等包周期资源时整组声明并传给资源:

```json
"charging_mode": {
  "default": "postPaid",
  "description": "Billing mode: postPaid (pay-as-you-go)or prePaid (yearly/monthly).Default: postPaid.",
  "type": "string", "nullable": false,
  "validation": {"condition": "${contains([\"postPaid\",\"prePaid\"], var.charging_mode)}", "error_message": "Invalid input, please re-enter."}
},
"charging_unit": {
  "default": "month",
  "description": "Subscription period type: month or year, effective only in prePaid mode.Default: month.",
  "type": "string", "nullable": false,
  "validation": {"condition": "${contains([\"month\",\"year\"], var.charging_unit)}", "error_message": "Invalid input, please re-enter."}
},
"charging_period": {
  "default": 1,
  "description": "Subscription period: 1-9 (months) or 1-3 (years), effective only in prePaid mode.",
  "type": "number", "nullable": false,
  "validation": {"condition": "${length(regexall(\"^[1-9]$\",var.charging_period))>0}", "error_message": "The subscription period must be between 1 and 9; if you select annual billing, please enter a value between 1 and 3."}
}
```

资源侧对应字段:`charging_mode`、`period_unit` 取 var.charging_unit、`period` 取 var.charging_period。EIP 带宽计费 `charge_mode: "traffic"` 与此三件套是不同概念,固定值直接写。

## 6. 数量类 count / node count

`type: number`,用 `contains([3,4,5,...], var.xxx)` 约束枚举,或 regexall 限制位数;注意集群最小 3 节点这类多节点方案用 contains 列表,默认值落在最小值。

## 7. 企业项目 enterprise_project_id

默认 `"0"` 即 default 项目,校验 `^[0-9a-f]{32}$|^0$`。模板按需声明;不涉及企业项目的方案省略。

## 8. 可用区 availability_zone

两种官方形态:数据源 `huaweicloud_availability_zones` 自动选择为主流,285 处;或变量 + `contains` 白名单。优先数据源方案,除非架构明确要求固定 AZ。

## 9. VPC 网段 vpc_cidr

默认 `192.168.0.0/16`,其次 `10.10.0.0/16`、`172.16.0.0/16`;subnet 用 `${huaweicloud_vpc.vpc.cidr}`,gateway 取网段第一个可用地址如 `192.168.0.1`。

## 10. 凭据类 ak / sk

仅 FunctionGraph 访问 OBS 等 serverless 方案需要:两个变量均 `sensitive: true`、`default: ""`。禁止任何真实凭据默认值。

## description 风格

官方 632 份语料变量级 description 全量统计(2167+ 条)的四条铁律,新交付一律遵守:

- **多句式**(占 69%):用句号分隔 2~4 句,标准三段结构=`定位句。取值范围:范围句。默认为<值>。`;不写逗号连接的长单句流;51% 含"取值范围:"引导词;
- **默认句**:"默认为<值>。"收尾(主流);无默认值的必填参数不写默认句;
- **句号结尾**(85% 的官方描述以句号/英文句点结尾),禁止无结尾标点的残句;官方语料其余 14% 无句号属既有缺陷,`references/examples/` 镜像样例保留官方原貌、检查器对该目录豁免,**正式交付物一律补句号**;
- **官方高频整句优先照抄、只替换方案特定值**,不自行改写句式(如 ecs_flavor 的"支持弹性云服务器 ECS及华为云Flexus 云服务器X实例"定位句在 232 份官方模板几乎全部起头)。

各类参数的官方高频句式(直接照抄改值):

- 实例规格:"云服务器实例规格,支持弹性云服务器 ECS及华为云Flexus 云服务器X实例。Flexus 云服务器X实例规格ID命名规则为x1.?u.?g,例如2vCPUs4GiB规格ID为x1.2u.4g,具体华为云Flexus 云服务器X实例规格请参考控制台。弹性云服务器 ECS规格请参考部署指南配置。默认<值>。"
- 密码类(238 份主流):"弹性云服务器初始密码,创建完成后,请参考部署指南登录ECS控制台修改密码。取值范围:长度为8-26位,密码至少必须包含大写字母、小写字母、数字和特殊字符(!@$%^-_=+[{}]:,./?)中的三种,密码不能包含用户名或用户名的逆序。管理员帐户为root。"——密码类标配三个半句:"创建完成后请参考部署指南修改密码"、"不能包含用户名或用户名的逆序"、"管理员帐户为root"
- 磁盘:"云服务器系统盘大小,磁盘类型默认为高IO,单位:GB,取值范围:40~1,024,不支持缩盘。默认为40。"——范围用波浪号"~"(官方高频),单位写"以GB为单位/单位:GB"不后置在参数名括号里
- EIP:"弹性公网IP带宽大小,该模板采用按流量计费。取值范围:1~300Mbit/s。默认为300。"——"该模板采用××计费"是官方定位句式,不写裸三字"按流量计费"
- 计费三件套(100/91/103 份主流):补齐"默认自动扣费""此时该参数为必填参数"两个官方标配半句
- 自造词禁令:"SSH 管理源"类官方不存在的术语不进入 description;源地址类参数用完整语义句+安全建议(若保留该参数)
- 中国站与国际站默认中文;国际站英文版仅在用户明确要求时交付,两版措辞对照参考官方双版样例 mongodb ap-southeast-3;
- 引用页面合同时措辞与页面提示一致,便于用户对照。

## 变量面裁剪(官方 0 份暴露的参数不声明)

用户不需要配置的字段不声明为变量(官方语料证据):

- **SSH/源 IP 类参数**:632 份官方语料 **0 份**暴露"管理源 IP"类用户变量。官方对 22 端口入方向全部在模板内固定 CIDR:主流写 CloudShell 出口 IP——中国站(cn-\*)`121.36.59.153/32`(13 份一致)、国际站(全部 intl 区域)`119.8.185.245/32`(15 份跨区域一致,intl 模板误用 cn IP 属官方跨站缺陷勿复刻);备选 VPC 内网段(`172.16.0.0/24`,39 份,仅内网运维方案)。**22 端口禁止 `0.0.0.0/0`**(官方仅 2/632 且属已知缺陷,检查器 FAIL)。用户需要本地 SSH 时通过手册"安全组规则修改"小节自行收紧,不在模板制造填错即断连的参数。
- **按流量计费的 EIP 带宽**:Flexus+按流量方案 8 份中仅 2 份暴露带宽参数;按流量计费带宽只限速不计费,用户调节无成本收益。直接硬编码 `bandwidth { charge_mode = "traffic", share_type = "PER", size = 300 }`,不声明变量。
- **磁盘大小等低决策价值参数**:对齐同构官方建站方案(wangmarket 不暴露 disk);单机建站类默认硬编码 40,集群/大数据类才暴露变量。
- 保留的变量面按官方同构方案密度控制:建站类 5~7 个(名称/规格/云服务器密码/数据库密码/计费三件套),复杂方案 10~12 个。数据库密码在官方建站类全部暴露(wangmarket 两个、wordpress 两个),必须保留。
