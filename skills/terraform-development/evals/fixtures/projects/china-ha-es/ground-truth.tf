terraform {
  required_providers {
    huaweicloud = {
      source  = "huawei.com/provider/huaweicloud"
      version = "1.40.1"
    }
  }
}

provider "huaweicloud" {
  cloud = "myhuaweicloud.com"
  endpoints {
    iam = "iam.cn-north-4.myhuaweicloud.com"
    dns = "dns.cn-north-4.myhuaweicloud.com"
  }
  insecure = true
  region   = "cn-north-4"
  auth_url = "https://iam.cn-north-4.myhuaweicloud.com/v3"
}

variable "vpc_name" {
  default     = "building-an-ha-elasticsearch-cluster-demo"
  description = "虚拟私有云 VPC名称，该模板使用新建VPC，不允许重名。取值范围：1-57个字符，支持中文、英文字母、数字、_（下划线）、-（中划线）、.（点）。默认：building-an-ha-elasticsearch-cluster-demo。"
  type        = string
  nullable    = false
}

variable "security_group_name" {
  default     = "building-an-ha-elasticsearch-cluster-demo"
  description = "安全组名称。该模板使用新建安全组，安全组规则请参考部署指南进行配置。取值范围：1-64个字符，支持数字、字母、中文、_(下划线)、-（中划线）、.（点）。默认：building-an-ha-elasticsearch-cluster-demo。"
  type        = string
  nullable    = false
}

variable "ecs_name" {
  default     = "building-an-ha-elasticsearch-cluster-demo"
  description = "弹性云服务器 ECS名称，不支持重名。命名方式为{ecs_name}-master、{ecs_name}-esx（x取[1,2]）、{ecs_name}-kibana。取值范围：1-57个字符，英文字母、数字、_（下划线）、-（中划线）、.（点）。默认：building-an-ha-elasticsearch-cluster-demo。"
  type        = string
  nullable    = false
  validation {
    condition     = length(regexall("^[\\w-\\.]{1,57}$", var.ecs_name)) > 0
    error_message = "Invalid input. Please re-enter."
  }
}

variable "es_ecs_count" {
  default     = 3
  description = "Elasticsearch集群服务器个数。取值为1时，部署单机版Elasticsearch环境；取值为3，部署集群版Elasticsearch环境。默认：3。"
  type        = "number"
  nullable    = "false"
  validation {
    condition     = contains([1, 3], var.es_ecs_count)
    error_message = "Invalid input, please re-enter."
  }
}

variable "kibana_ecs_flavor" {
  default     = "s6.large.2"
  description = "Kibana服务器规格。推荐使用2vCPUs4GB及以上规格，其他规格请参考部署指南。默认：s6.large.2。"
  type        = string
  nullable    = false
  validation {
    condition     = length(regexall("^[a-z][a-z0-9]{0,3}\\.(x||[1-9][0-9]{0,1}x)large\\.[1-9][0-9]{0,1}$", var.kibana_ecs_flavor)) > 0
    error_message = "Pulsar flavor Invalid input. Please re-enter."
  }
}

variable "es_ecs_flavor" {
  default     = "s6.xlarge.2"
  description = "ElasticSearch服务器规格。推荐使用4vCPUs8GB及以上规格，其他规格请参考部署指南。默认：s6.xlarge.2。"
  type        = string
  nullable    = false
  validation {
    condition     = length(regexall("^[a-z][a-z0-9]{0,3}\\.(x|[1-9][0-9]{0,1}x)large\\.[1-9][0-9]{0,1}$", var.es_ecs_flavor)) > 0
    error_message = "Pulsar flavor Invalid input. Please re-enter."
  }
}

variable "system_disk_size" {
  default     = 100
  description = "弹性云服务器 ECS系统盘大小，磁盘类型默认高IO，以GB为单位。取值范围：40-1,024，不支持缩盘。默认：100。"
  type        = "number"
  nullable    = "false"
  validation {
    condition     = length(regexall("^([4-9]\\d|[1-9]\\d{2}|10[0-1][0-9]|102[0-4])$", var.system_disk_size)) > 0
    error_message = "Invalid input, please re-enter."
  }
}

variable "ecs_password" {
  default     = ""
  description = "弹性云服务器 ECS密码。取值范围：长度为8-26个字符，密码至少包含大写字母、小写字母、数字和特殊字符（!@$%^-_=+[{()}]:,./?~#*）中的三种，Windows系统密码不能包含用户名或用户名的逆序，不能包含用户名中超过两个连续字符的部分。管理员账户默认root。"
  type        = string
  nullable    = false
  sensitive   = true
}

variable "charging_mode" {
  default     = "postPaid"
  description = "计费模式，默认自动扣费。可选值为：postPaid（按需计费）、prePaid（包年包月）。默认：postPaid。"
  type        = string
  nullable    = false
  validation {
    condition     = contains(["postPaid", "prePaid"], var.charging_mode)
    error_message = "Invalid input, please re-enter."
  }
}

variable "charging_unit" {
  default     = "month"
  description = "订购周期类型。仅当charging_mode为prePaid（包年/包月）生效，此时该参数为必填参数。可选值为：month（月），year（年）。默认：month。"
  type        = string
  nullable    = false
  validation {
    condition     = contains(["month", "year"], var.charging_unit)
    error_message = "Invalid input, please re-enter."
  }
}

variable "charging_period" {
  default     = 1
  description = "订购周期。仅当charging_mode为prePaid（包年/包月）生效，此时该参数为必填参数。当charging_unit=month（周期类型为月）时，取值：1-9；当charging_unit=year（周期类型为年）时，取值：1-3。默认订购1个月。"
  type        = "number"
  nullable    = false
  validation {
    condition     = length(regexall("^[1-9]$", var.charging_period)) > 0
    error_message = "Invalid input, please re-enter."
  }
}

data "huaweicloud_availability_zones" "availability_zones" {
}

data "huaweicloud_images_image" "centos" {
  name        = "CentOS 7.6 64bit"
  visibility  = "public"
  most_recent = true
}

resource "huaweicloud_vpc" "vpc" {
  name = var.vpc_name
  cidr = "172.16.0.0/16"
}

resource "huaweicloud_vpc_subnet" "subnet" {
  availability_zone = data.huaweicloud_availability_zones.availability_zones.names[0]
  name              = "${var.vpc_name}-subnet"
  cidr              = "172.16.1.0/24"
  gateway_ip        = "172.16.1.1"
  vpc_id            = huaweicloud_vpc.vpc.id
}

resource "huaweicloud_networking_secgroup" "secgroup" {
  name = var.security_group_name
}

resource "huaweicloud_compute_servergroup" "servergroup-es" {
  name     = "${var.ecs_name}-es"
  policies = ["anti-affinity"]
}

resource "huaweicloud_networking_secgroup_rule" "allow_ping" {
  security_group_id = huaweicloud_networking_secgroup.secgroup.id
  description       = "允许ping程序测试弹性云服务器的连通性"
  direction         = "ingress"
  ethertype         = "IPv4"
  protocol          = "icmp"
  remote_ip_prefix  = "0.0.0.0/0"
}

resource "huaweicloud_networking_secgroup_rule" "allow_ssh_linux" {
  security_group_id = huaweicloud_networking_secgroup.secgroup.id
  description       = "允许SSH远程连接Linux弹性云服务器"
  direction         = "ingress"
  ethertype         = "IPv4"
  protocol          = "tcp"
  ports             = 22
  remote_ip_prefix  = "172.16.0.0/16"
}

resource "huaweicloud_networking_secgroup_rule" "es" {
  security_group_id = huaweicloud_networking_secgroup.secgroup.id
  description       = "允许访问ElasticSearch"
  direction         = "ingress"
  ethertype         = "IPv4"
  protocol          = "tcp"
  ports             = 9200
  remote_ip_prefix  = "0.0.0.0/0"
}

resource "huaweicloud_networking_secgroup_rule" "kibana" {
  security_group_id = huaweicloud_networking_secgroup.secgroup.id
  description       = "允许访问Kibana"
  direction         = "ingress"
  ethertype         = "IPv4"
  protocol          = "tcp"
  ports             = 5601
  remote_ip_prefix  = "172.16.0.0/16"
}

resource "huaweicloud_vpc_eip" "myeip" {
  count = 2
  bandwidth {
    charge_mode = "traffic"
    name        = "${var.ecs_name}_eip"
    share_type  = "PER"
    size        = 300
  }
  publicip {
    type = "5_bgp"
  }
  charging_mode = "postPaid"
}

resource "huaweicloud_compute_instance" "es-master" {
  depends_on                  = ["local.slave_ecs"]
  name                        = "${var.ecs_name}-master"
  availability_zone           = data.huaweicloud_availability_zones.availability_zones.names[0]
  image_id                    = data.huaweicloud_images_image.centos.id
  flavor_id                   = var.es_ecs_flavor
  security_group_ids          = ["${huaweicloud_networking_secgroup.secgroup.id}"]
  system_disk_type            = "SAS"
  system_disk_size            = var.system_disk_size
  admin_pass                  = var.ecs_password
  delete_disks_on_termination = true
  network {
    uuid = huaweicloud_vpc_subnet.subnet.id
  }
  scheduler_hints {
    group = huaweicloud_compute_servergroup.servergroup-es.id
  }
  charging_mode = var.charging_mode
  period_unit   = var.charging_unit
  period        = var.charging_period
  eip_id        = huaweicloud_vpc_eip.myeip[0].id
  agent_list    = "hss,ces"
  user_data     = <<-EOT
#!/bin/bash
echo 'root:${var.ecs_password}'|chpasswd
wget -P /root/ https://documentation-samples.obs.cn-north-4.myhuaweicloud.com/solution-as-code-publicbucket/solution-as-code-moudle/building-a-high-availability-elasticsearch-cluster/userdata/install_elasticsearch_master.sh
chmod 700 /root/install_elasticsearch_master.sh
source /root/install_elasticsearch_master.sh ${var.ecs_password} ${local.slave_ecs[0]} > /tmp/install_elasticsearch_master.log 2>&1
rm -rf /root/install_elasticsearch_master.sh
  EOT
}

resource "huaweicloud_compute_instance" "elasticserach" {
  count                       = var.es_ecs_count - 1
  name                        = "${var.ecs_name}-es${count.index + 1}"
  availability_zone           = data.huaweicloud_availability_zones.availability_zones.names[count.index]
  image_id                    = data.huaweicloud_images_image.centos.id
  flavor_id                   = var.es_ecs_flavor
  security_group_ids          = ["${huaweicloud_networking_secgroup.secgroup.id}"]
  system_disk_type            = "SAS"
  system_disk_size            = var.system_disk_size
  admin_pass                  = var.ecs_password
  delete_disks_on_termination = true
  network {
    uuid = huaweicloud_vpc_subnet.subnet.id
  }
  scheduler_hints {
    group = huaweicloud_compute_servergroup.servergroup-es.id
  }
  charging_mode = var.charging_mode
  period_unit   = var.charging_unit
  period        = var.charging_period
  agent_list    = "hss,ces"
  user_data     = <<-EOT
#!/bin/bash
echo 'root:${var.ecs_password}'|chpasswd
wget -P /root/ https://documentation-samples.obs.cn-north-4.myhuaweicloud.com/solution-as-code-publicbucket/solution-as-code-moudle/building-a-high-availability-elasticsearch-cluster/userdata/install_elasticsearch_slave.sh
chmod 700 /root/install_elasticsearch_slave.sh
source /root/install_elasticsearch_slave.sh ${count.index + 2} > /tmp/install_elasticsearch_slave.log 2>&1
rm -rf /root/install_elasticsearch_slave.sh
  EOT
}

resource "huaweicloud_compute_instance" "kibana" {
  depends_on                  = ["huaweicloud_compute_instance.es-master", "local.slave_ecs"]
  name                        = "${var.ecs_name}-kibana"
  availability_zone           = data.huaweicloud_availability_zones.availability_zones.names[0]
  image_id                    = data.huaweicloud_images_image.centos.id
  flavor_id                   = var.kibana_ecs_flavor
  security_group_ids          = ["${huaweicloud_networking_secgroup.secgroup.id}"]
  system_disk_type            = "SAS"
  system_disk_size            = var.system_disk_size
  admin_pass                  = var.ecs_password
  delete_disks_on_termination = true
  network {
    uuid = huaweicloud_vpc_subnet.subnet.id
  }
  charging_mode = var.charging_mode
  period_unit   = var.charging_unit
  period        = var.charging_period
  agent_list    = "hss,ces"
  eip_id        = huaweicloud_vpc_eip.myeip[1].id
  user_data     = <<-EOT
#!/bin/bash
echo 'root:${var.ecs_password}'|chpasswd
wget -P /root/ https://documentation-samples.obs.cn-north-4.myhuaweicloud.com/solution-as-code-publicbucket/solution-as-code-moudle/building-a-high-availability-elasticsearch-cluster/userdata/install_kibana.sh
chmod 700 /root/install_kibana.sh
source /root/install_kibana.sh ${var.ecs_password} ${huaweicloud_compute_instance.es-master.access_ip_v4} ${var.es_ecs_count} ${local.slave_ecs[0]} > /tmp/install_kibana.log 2>&1
rm -rf /root/install_kibana.sh
  EOT
}

output "访问Kibana" {
  value = "部署成功后，脚本开始执行，耐心等待大约20分钟左右（受网络波动影响）。请在浏览器输入网址：http://${huaweicloud_vpc_eip.myeip[1].address}:5601，即可访问Kibana管理控制台。"
}

output "访问Elasticsearch" {
  value = "部署成功后，脚本开始执行，耐心等待大约20分钟左右（受网络波动影响）。Elasticsearch后台服务IP地址：${huaweicloud_compute_instance.es-master.access_ip_v4} ${join(" ", huaweicloud_compute_instance.elasticserach[*].access_ip_v4)}。请在浏览器输入：http://任意一个IP地址:9200，即可访问Elasticsearch。"
}

