terraform {
  required_providers {
    huaweicloud = {
      source  = "huawei.com/provider/huaweicloud"
      version = ">=1.35.2"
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
  default     = "highly-available-rabbitmq-cluster_demo"
  description = "虚拟私有云名称，该模板新建VPC，不允许重名。取值范围：1-52个字符，支持数字、字母、中文、_(下划线)、-（中划线）、.（点）。默认：highly-available-rabbitmq-cluster_demo"
  type        = string
  nullable    = "false"
}

variable "secgroup_name" {
  default     = "highly-available-rabbitmq-cluster_demo"
  description = "安全组名称，该模板新建安全组，安全组规则请参考部署指南进行配置。取值范围：1-64个字符，支持数字、字母、中文、_(下划线)、-（中划线）、.（点）。默认：highly-available-rabbitmq-cluster_demo"
  type        = string
}

variable "ecs_name" {
  default     = "highly-available-rabbitmq-cluster-demo"
  description = "弹性云服务器名称，不允许重名。命名方式为{ecs_name}-node01、{ecs_name}-node02、{ecs_name}-node03。取值范围：1-57个字符，支持小写字母、数字、中划线（-）。默认：highly-available-rabbitmq-cluster-demo"
  type        = string
  nullable    = "false"
}

variable "ecs_flavor" {
  default     = "s6.medium.2"
  description = "弹性云服务器规格,其他规格参考部署指南配置。默认s6.medium.2（s6|1vCPUs|2GiB）。"
  type        = string
  nullable    = "false"
}

variable "ecs_password" {
  default     = ""
  description = "弹性云服务器初始密码，创建完成后，请参考部署指南登录ECS控制台修改密码。取值范围：长度为8-26位，密码至少必须包含大写字母、小写字母、数字和特殊字符（!@$%^-_=+[{}]:,./?）中的三种，密码不能包含用户名或用户名的逆序。管理员帐户为root。"
  type        = string
  nullable    = "false"
  sensitive   = "true"
}

variable "system_disk_size" {
  default     = 40
  description = "指定系统盘大小，以GB为单位，取值范围为1～1024，不支持缩盘。默认为40。"
  type        = "number"
  nullable    = "false"
}

variable "data_disk_size" {
  default     = 100
  description = "指定数据盘大小，以GB为单位，取值范围为10～32768。默认为100。"
  type        = "number"
  nullable    = "false"
}

variable "charging_mode" {
  default     = "postPaid"
  description = "计费模式，默认自动扣费，取值为prePaid（包年包月）或postPaid（按需计费），默认为postPaid。"
  type        = string
  nullable    = "false"
}

variable "charging_unit" {
  default     = "month"
  description = "包年包月。有效值为“year”或“month”。当charging_mode（计费模式）为prePaid时，此选项为必填项。默认为month。"
  type        = string
  nullable    = "false"
}

variable "charging_period" {
  default     = 1
  description = "包年包月时长，当charging_unit取值为“year”,取值范围为1～3;取值为“month”,取值范围为1～9。当charging_mode（计费模式）为prePaid时，此选项为必填项。默认为1。"
  type        = "number"
  nullable    = "false"
}

variable "eip_bandwidth_size" {
  default     = 5
  description = "弹性公网IP带宽大小，该模板采用按带宽计费。取值范围为1～2000Mbit/s。默认值为5Mbit/s"
  type        = "number"
  nullable    = "false"
}

variable "RabbitMQ_username" {
  default     = "admin"
  description = "RabbitMQ的用户名。取值范围：长度为5-16位，用户名只包含字母或者包含字母和数字的组合，默认值为admin"
  type        = string
  nullable    = "false"
}

variable "RabbitMQ_password" {
  default     = ""
  description = "RabbitMQ的用户密码，创建完成后，请参考部署指南修改密码。取值范围：长度为6-12位，密码必须包含大写字母、小写字母、数字和特殊字符（!@$#%^-=+,./?）"
  type        = string
  nullable    = "false"
  sensitive   = "true"
}

data "huaweicloud_availability_zones" "availability_zones" {
}

data "huaweicloud_images_image" "CentOS" {
  most_recent = true
  name        = "CentOS 7.6 64bit"
  visibility  = "public"
}

resource "huaweicloud_vpc" "vpc" {
  cidr = "172.16.0.0/24"
  name = var.vpc_name
}

resource "huaweicloud_vpc_subnet" "subnet" {
  availability_zone = data.huaweicloud_availability_zones.availability_zones.names[0]
  cidr              = huaweicloud_vpc.vpc.cidr
  gateway_ip        = "172.16.0.1"
  name              = "${var.vpc_name}_subnet"
  vpc_id            = huaweicloud_vpc.vpc.id
}

resource "huaweicloud_networking_secgroup" "secgroup" {
  name = var.secgroup_name
}

resource "huaweicloud_networking_secgroup_rule" "allow_ping" {
  description       = "允许ping程序测试弹性云服务器的连通性"
  direction         = "ingress"
  ethertype         = "IPv4"
  protocol          = "icmp"
  remote_ip_prefix  = "0.0.0.0/0"
  security_group_id = huaweicloud_networking_secgroup.secgroup.id
}

resource "huaweicloud_networking_secgroup_rule" "allow_ssh_linux" {
  description       = "允许SSH远程连接Linux弹性云服务器"
  direction         = "ingress"
  ethertype         = "IPv4"
  ports             = 22
  protocol          = "tcp"
  remote_ip_prefix  = "121.36.59.153/32"
  security_group_id = huaweicloud_networking_secgroup.secgroup.id
}

resource "huaweicloud_networking_secgroup_rule" "allow_web" {
  description       = "RabbitMQ服务web页面的端口"
  direction         = "ingress"
  ethertype         = "IPv4"
  ports             = 15672
  protocol          = "tcp"
  remote_ip_prefix  = "0.0.0.0/0"
  security_group_id = huaweicloud_networking_secgroup.secgroup.id
}

resource "huaweicloud_networking_secgroup_rule" "allow_RabbitMQ" {
  description       = "RabbitMQ服务的端口"
  direction         = "ingress"
  ethertype         = "IPv4"
  ports             = 5672
  protocol          = "tcp"
  remote_ip_prefix  = "0.0.0.0/0"
  security_group_id = huaweicloud_networking_secgroup.secgroup.id
}

resource "huaweicloud_networking_secgroup_rule" "allow_server" {
  description       = "server间内部通信端口"
  direction         = "ingress"
  ethertype         = "IPv4"
  ports             = 25672
  protocol          = "tcp"
  remote_ip_prefix  = "0.0.0.0/0"
  security_group_id = huaweicloud_networking_secgroup.secgroup.id
}

resource "huaweicloud_networking_secgroup_rule" "allow_erlang" {
  description       = "erlang分发服务器端口"
  direction         = "ingress"
  ethertype         = "IPv4"
  ports             = 4369
  protocol          = "tcp"
  remote_ip_prefix  = "0.0.0.0/0"
  security_group_id = huaweicloud_networking_secgroup.secgroup.id
}

resource "huaweicloud_vpc_eip" "myeip" {
  bandwidth {
    charge_mode = "bandwidth"
    name        = "${var.ecs_name}_eip"
    share_type  = "PER"
    size        = var.eip_bandwidth_size
  }
  count         = 3
  charging_mode = var.charging_mode
  period_unit   = var.charging_unit
  period        = var.charging_period
  publicip {
    type = "5_bgp"
  }
}

resource "huaweicloud_compute_instance" "node01" {
  eip_id             = huaweicloud_vpc_eip.myeip[0].id
  name               = "${var.ecs_name}-node01"
  image_id           = data.huaweicloud_images_image.CentOS.id
  flavor_id          = var.ecs_flavor
  security_group_ids = ["${huaweicloud_networking_secgroup.secgroup.id}"]
  availability_zone  = data.huaweicloud_availability_zones.availability_zones.names[0]
  system_disk_type   = "SAS"
  system_disk_size   = var.system_disk_size
  charging_mode      = var.charging_mode
  period_unit        = var.charging_unit
  period             = var.charging_period
  admin_pass         = var.ecs_password
  data_disks {
    size = var.data_disk_size
    type = "SAS"
  }
  delete_disks_on_termination = true
  network {
    fixed_ip_v4 = "172.16.0.30"
    uuid        = huaweicloud_vpc_subnet.subnet.id
  }
  user_data = <<-EOT
#!/bin/bash
echo 'root:${var.ecs_password}'|chpasswd
wget -P /tmp/ https://documentation-samples.obs.cn-north-4.myhuaweicloud.com/solution-as-code-publicbucket/solution-as-code-moudle/build-a-highly-available-RabbitMQ-cluster/userdata/install_node01.sh
bash /tmp/install_node01.sh ${var.ecs_name}
rm -rf/tmp/install_node01.sh
  EOT
}

resource "huaweicloud_compute_instance" "node02" {
  depends_on         = ["huaweicloud_compute_instance.node01", "huaweicloud_compute_instance.node03"]
  eip_id             = huaweicloud_vpc_eip.myeip[1].id
  name               = "${var.ecs_name}-node02"
  image_id           = data.huaweicloud_images_image.CentOS.id
  flavor_id          = var.ecs_flavor
  security_group_ids = ["${huaweicloud_networking_secgroup.secgroup.id}"]
  availability_zone  = data.huaweicloud_availability_zones.availability_zones.names[1]
  system_disk_type   = "SAS"
  system_disk_size   = var.system_disk_size
  charging_mode      = var.charging_mode
  period_unit        = var.charging_unit
  period             = var.charging_period
  admin_pass         = var.ecs_password
  data_disks {
    size = var.data_disk_size
    type = "SAS"
  }
  delete_disks_on_termination = true
  network {
    fixed_ip_v4 = "172.16.0.31"
    uuid        = huaweicloud_vpc_subnet.subnet.id
  }
  user_data = <<-EOT
#!/bin/bash
echo 'root:${var.ecs_password}'|chpasswd
wget -P /tmp/ https://documentation-samples.obs.cn-north-4.myhuaweicloud.com/solution-as-code-publicbucket/solution-as-code-moudle/build-a-highly-available-RabbitMQ-cluster/userdata/install_node02.sh
bash /tmp/install_node02.sh ${var.ecs_name} ${var.ecs_password} ${var.RabbitMQ_username} ${var.RabbitMQ_password}
rm -rf/tmp/install_node02.sh
  EOT
}

resource "huaweicloud_compute_instance" "node03" {
  depends_on         = ["huaweicloud_compute_instance.node01"]
  eip_id             = huaweicloud_vpc_eip.myeip[2].id
  name               = "${var.ecs_name}-node03"
  image_id           = data.huaweicloud_images_image.CentOS.id
  flavor_id          = var.ecs_flavor
  security_group_ids = ["${huaweicloud_networking_secgroup.secgroup.id}"]
  availability_zone  = data.huaweicloud_availability_zones.availability_zones.names[2]
  system_disk_type   = "SAS"
  system_disk_size   = var.system_disk_size
  charging_mode      = var.charging_mode
  period_unit        = var.charging_unit
  period             = var.charging_period
  admin_pass         = var.ecs_password
  data_disks {
    size = var.data_disk_size
    type = "SAS"
  }
  delete_disks_on_termination = true
  network {
    fixed_ip_v4 = "172.16.0.32"
    uuid        = huaweicloud_vpc_subnet.subnet.id
  }
  user_data = <<-EOT
#!/bin/bash
echo 'root:${var.ecs_password}'|chpasswd
wget -P /tmp/ https://documentation-samples.obs.cn-north-4.myhuaweicloud.com/solution-as-code-publicbucket/solution-as-code-moudle/build-a-highly-available-RabbitMQ-cluster/userdata/install_node03.sh
bash /tmp/install_node03.sh ${var.ecs_name} ${var.ecs_password}
rm -rf/tmp/install_node03.sh
  EOT
}

output "验证" {
  value = "部署成功,请参考部署指南中的开始使用进行验证."
}

output "节点1访问" {
  value = "在浏览器页面访问http://${huaweicloud_vpc_eip.myeip[0].address}:15672"
}

output "节点2访问" {
  value = "在浏览器页面访问http://${huaweicloud_vpc_eip.myeip[1].address}:15672"
}

output "节点3访问" {
  value = "在浏览器页面访问http://${huaweicloud_vpc_eip.myeip[2].address}:15672"
}

