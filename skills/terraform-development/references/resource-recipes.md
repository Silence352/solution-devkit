# 高频资源配方

从归档 632 份官方模板统计的资源使用频率与字段配方,Top 类型按出现次数。写资源时对照本配方核对必填字段与官方惯用形态;镜像、规格、版本等具体字段取值仍按方案核实。各资源家族的完整可运行样例见 [examples/](examples/),场景覆盖矩阵见其 README。

## 数据源

几乎每个 ECS 方案都有的固定开场。

```json
"data": {
  "huaweicloud_availability_zones": {"az": {}},
  "huaweicloud_images_image": {
    "image": {"most_recent": true, "name": "Ubuntu 22.04 server 64bit", "visibility": "public"}
  }
}
```

- `huaweicloud_images_image`,327 处:按镜像名 + `visibility: public` + `most_recent` 查询。镜像名必须按目标站点区域核实,不跨区域照搬。
- `huaweicloud_availability_zones`,285 处:默认让 Provider 选择 AZ;需要固定时用 `data...az.names[0]` 等索引。

## 网络四件套

### huaweicloud_vpc / vpc_subnet

```json
"huaweicloud_vpc": {"vpc": {"cidr": "192.168.0.0/16", "name": "${var.solution_name}-vpc"}},
"huaweicloud_vpc_subnet": {
  "subnet": {
    "cidr": "${huaweicloud_vpc.vpc.cidr}",
    "gateway_ip": "192.168.0.1",
    "name": "${var.solution_name}-subnet",
    "vpc_id": "${huaweicloud_vpc.vpc.id}"
  }
}
```

### huaweicloud_networking_secgroup,402 处

只有 `name`,按 `<前缀>-sg`。

### huaweicloud_networking_secgroup_rule

1192 处,第一大资源。

每条规则官方必填齐:`security_group_id`、`direction`、`ethertype` 为 IPv4、`protocol`、`ports` 单端口可直接数字、`remote_ip_prefix`、`description`——1183/1192,**每条规则都写用途说明**。

- 入方向来源:`<vpc-cidr>` 内部互访;确认公网的入口用 `0.0.0.0/0`;ICMP 探活常见 `0.0.0.0/0`。
- **22 端口规则(硬性)**:
  - **禁止** `remote_ip_prefix = "0.0.0.0/0"`——632 份官方语料仅 2 份(0.3%,discuz 与 RabbitMQ 旧版)全网开 22,属官方已知缺陷,不得复刻。
  - **22 端口不入变量**:官方语料 0 份暴露 SSH 源 IP 类参数,入方向固定 CIDR 硬编码。
  - **CloudShell 出口 IP 常量表(官方语料逐字实证,跨区域一致)**:中国站(cn-\*)用 `121.36.59.153/32`(cn 区域 13 份一致);国际站(全部 intl 区域:ap-southeast-1/2/3、me-east-1、sa-brazil-1、af-south-1 等)用 `119.8.185.245/32`(15 份跨区域一致)。intl 模板误用 `121.36.59.153/32` 是官方跨站缺陷(RabbitMQ 系列 6 份),勿复刻。
  - 备选:VPC 内网段(`172.16.0.0/24` 等,39 份主流第一,仅 VPC 内 SSH)——方案明确只内网运维时用;默认推荐 CloudShell IP(用户可从控制台网页终端登录)。
  - `description` 推荐 CloudShell 语义句(同时解释为何只开一个 IP):中国站/中文版"CloudShell默认端口，通过CloudShell登录云服务器";国际站英文版"Cloud Shell default port, used to log in the application server"。
  - 用户需要本地 SSH 时按手册"安全组规则修改"小节自行收紧,不通过模板参数。
- 业务端口与部署进度端口(80/443/3030 等)在正式版面向公网保持 `0.0.0.0/0`(aims 官方口径);测试版按 dual-version.md 收紧为测试机出口 `/32`。
- 规则 `description` 用官方高频句照抄:"允许SSH远程连接Linux弹性云服务器"(49 份逐字一致)、"允许使用HTTP协议访问网站"(20 份)、"允许使用HTTPS协议访问网站"(13 份)、"允许ping程序测试弹性云服务器的连通性"(91 份);自定义端口用途用官方句式"××的默认端口"或"允许××",句号结尾。
- 本 Skill 双版本规则:测试版仅测试机出口 `/32`,见 dual-version.md。

### huaweicloud_vpc_eip,406 处

```json
"huaweicloud_vpc_eip": {
  "sqlbot_eip": {
    "name": "${var.solution_name}-sqlbot-ecs-eip",
    "bandwidth": {
      "name": "${var.solution_name}-sqlbot-ecs-bandwidth",
      "share_type": "PER",
      "size": "${var.sqlbot_eip_size}",
      "charge_mode": "traffic"
    },
    "publicip": {"type": "5_bgp"},
    "charging_mode": "postPaid"
  }
}
```
按流量计费时带宽只限速不计费,官方 Flexus 按流量方案 8 份仅 2 份暴露带宽变量;新交付默认硬编码 `size = 300` 不声明带宽变量,仅按带宽计费方案才暴露。名称按 `<前缀>-ecs-eip` 与带宽块内 `<前缀>-ecs-bandwidth`。


## 计算实例

### huaweicloud_compute_instance,627 处

官方字段配方按频率序:name、image_id 引用 images_image 数据源、security_group_ids 数组、network.uuid 为 subnet、flavor_id、system_disk_type 常见 SAS、system_disk_size、admin_pass、delete_disks_on_termination 为 true、agent_list 为 `"hss,ces"`、eip_id、charging 三件套、availability_zone 可选、data_disks 可选、user_data、tags。

```json
"huaweicloud_compute_instance": {
  "sqlbot_ecs": {
    "name": "${var.solution_name}-sqlbot-ecs",
    "image_id": "${data.huaweicloud_images_image.image.id}",
    "flavor_id": "${var.sqlbot_ecs_flavor}",
    "security_group_ids": ["${huaweicloud_networking_secgroup.secgroup.id}"],
    "system_disk_type": "SAS",
    "system_disk_size": "${var.sqlbot_system_disk_size}",
    "admin_pass": "${var.sqlbot_ecs_password}",
    "delete_disks_on_termination": true,
    "network": {"uuid": "${huaweicloud_vpc_subnet.subnet.id}"},
    "agent_list": "hss,ces",
    "eip_id": "${huaweicloud_vpc_eip.sqlbot_eip.id}",
    "charging_mode": "${var.charging_mode}",
    "period_unit": "${var.charging_unit}",
    "period": "${var.charging_period}",
    "user_data": "<见下>",
    "tags": {"app": "_sac_sqlbot"}
  }
}
```

要点:

- **实例登录密码双设置合同**:`admin_pass = "${var.ecs_password}"` 与 user_data 首行 `echo 'root:${var.ecs_password}' | chpasswd` 两处同时设置,引用同一个密码变量——官方 434 份生产模板中 342 份如此,含全部新一代模板,不要只写其一。密码变量 sensitive + 空默认。
- **业务密码**:数据库、消息队列等应用密码不进 chpasswd,作为安装脚本位置参数传入,如 `${var.RabbitMQ_password}`,见 `examples/rabbitmq.tf`。
- 标签:`tags: {"app": "_sac_<小写方案名>"}`,只加在 ECS 及使用的 CBR Vault 上,不加 VPC/子网/安全组/EIP。
- 修改 availability_zone、image_id、flavor_id 会重建实例,即 ForceNew;迭代已上线模板时保持地址不变。

### user_data 官方形态,644 处

官方生产模板的标准引导是短内联脚本:**首行设置实例密码 → 下载安装脚本 → 传参执行 → 清理**:

```json
"user_data": "#!/bin/bash\necho 'root:${var.sqlbot_ecs_password}' | chpasswd\nwget -P /root {{install-<app>.sh}}\nbash /root/install-<app>.sh ${huaweicloud_vpc_eip.sqlbot_eip.address} \nrm -rf /root/install-<app>.sh"
```

user_data 中的密码处理规则:

- **实例登录密码**:`admin_pass` 与引导首行 `echo 'root:${var.ecs_password}' | chpasswd` 两处同时设置,引用同一个密码变量——官方 434 份生产模板中 342 份如此,含全部新一代模板,详见 compute_instance 要点。
- **业务密码**:数据库、消息队列、应用后台等密码不进 chpasswd,作为安装脚本的位置参数传入,如 `bash /tmp/install_node02.sh ${var.ecs_name} ${var.RabbitMQ_username} ${var.RabbitMQ_password}`,见 `examples/rabbitmq.tf`。
- 一切密码均通过 `${var.xxx}` 插值引用:禁止明文密码、禁止把密码拼接进 URL、禁止在引导脚本中生成或回显密码。
- 密码设置方式在正式版与测试版中完全一致,不属于双版本允许差异。

本 Skill 的双版本约定在该形态上仅替换安装脚本地址:

- 正式版:wget 地址写 `{{install-<app>.sh}}`,即 userdata 脚本文件名占位,发布平台按文件名替换;
- 测试版:写 `{{userdata_url}}`,验证时注入私有 OBS 预签名链接;
- 安装逻辑本体放项目 `userdata/` 脚本,与端口、EIP、密码派生等 Terraform 参数保持一致。

部署进度包装器 start.sh 与 3030 端口观测仅在部署时间长、需要展示进度的方案集成,两版保持一致。

## 托管服务

### huaweicloud_evs_volume / compute_volume_attach

EVS 必填:availability_zone、name、volume_type、size、charging 三件套;attach:instance_id、volume_id、device 为 `/dev/sd` 系列。多盘场景用 `count` + `${format(...)}` 命名。

### huaweicloud_obs_bucket,161 处

必填 bucket;常用 `acl` 为 private、`multi_az: true`、`parallel_fs` 用于大数据场景。标签仅个别场景。连同 `obs_bucket_policy`、CDN 域名与 DNS 解析的完整样例见 `examples/cdn-intl.tf`。

### NAT 网关与共享出口,51/101 处

多台实例共享公网出口时用 `huaweicloud_nat_gateway`,必填 name、spec、subnet_id、vpc_id,加 `huaweicloud_nat_snat_rule` 的 floating_ip_id、nat_gateway_id、subnet_id;EIP 绑在 NAT 网关而不是每台 ECS,DNAT 按需发布端口。完整样例:`examples/mongodb-intl-en.tf`。

### CCE 容器集群,44 处

`huaweicloud_cce_cluster` + `huaweicloud_cce_node_pool` + `huaweicloud_cce_addon`,逐个 addon 引用 `huaweicloud_cce_addon_template` 数据源的 version;节点池密码变量 sensitive。完整样例:`examples/cce-app-intl.tf`。在集群上部署工作负载时配合 kubernetes Provider,参考归档 new-api HA 模式的多 Provider 写法。

### huaweicloud_rds_instance,61 处

必填:name、flavor、availability_zone、vpc_id、subnet_id、security_group_id、db 为 type+version、volume 在 ha 时配主备可用区;标配 `backup_strategy`,HA 配 `ha_replication_mode`;包周期带 charging 三件套。连同 `rds_database`、DCS、CSS、CBR、SFS Turbo、经典 ELB、agency 的完整样例见 `examples/magento-intl.tf`。

### huaweicloud_fgs_function + fgs_trigger,107/79 处

必填:name、app、memory_size、runtime、timeout、code_type、handler、code_url、agency、user_data 为函数配置 JSON 字符串。触发器按类型挂 `obs`/`timer`/`lts` 等块。凭据类变量 ak/sk sensitive。完整样例含 SMN、CES 告警规则与 CSMS 凭据数据源:`examples/serverless.tf`。

### huaweicloud_identity_agency,117 处,serverless 方案

name、delegated_service_name 为 `op_svc_evs`/`op_svc_obs` 等运维委托、project_role。样例:`examples/serverless.tf`、`examples/magento-intl.tf`。

### huaweicloud_compute_servergroup,91 处,HA 方案

name + `policies: ["anti-affinity"]`,实例加入其 members。完整样例:`examples/es.tf` 反亲和 + 角色分节点 + 选择性 EIP,`examples/rabbitmq.tf` 多节点集群。

## 输出 output

官方约定,410 个输出统计:

- 输出名用交付语言,中国站中文如 `<系统>访问地址`、`说明`,国际站英文如 `Description`、`<App> access address`。两站对照样例:`examples/sqlbot.tf` 与 `examples/sqlbot-intl.tf`。
- 访问地址 = `http(s)://EIP地址:端口`,直接在 value 里拼。
- 部署等待/使用说明写成一个 `说明`/`Description` 输出,告诉用户访问入口和就绪时间。
- 输出不带 description 属性,官方为 0%;本 Skill 按 terraform-method.md 执行。
- 禁止输出密码/凭据;仅输出用户可直接使用的入口和流程明确需要的 ID。
