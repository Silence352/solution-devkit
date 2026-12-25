terraform {
  required_providers {
    huaweicloud = { source = "huawei.com/provider/huaweicloud", version = ">=1.42.0" }
  }
}

provider "huaweicloud" {
  cloud = "myhuaweicloud.com"
  endpoints {
    iam = "iam.ap-southeast-3.myhuaweicloud.com"
    dns = "dns.ap-southeast-3.myhuaweicloud.com"
    bss = "bss-intl.myhuaweicloud.com"
  }
  insecure = true
  region   = "ap-southeast-3"
  auth_url = "https://iam.ap-southeast-3.myhuaweicloud.com/v3"
}

variable "vpc_name" {
  default     = "deploy-a-highly-available-mongodb_demo"
  description = "虚拟私有云名称，该模板新建VPC，不允许重名。取值范围：1-52个字符，支持数字、字母、_(下划线)、-（中划线）、.（点）。默认为deploy-a-highly-available-mongodb_demo"
  type        = string
  nullable    = "false"
  validation {
    condition     = length(regexall("^[\\w\\.-]{1,52}$", var.vpc_name)) > 0
    error_message = "Invalid input. Please re-enter."
  }
}

variable "secgroup_name" {
  default     = "deploy-a-highly-available-mongodb_demo"
  description = "安全组名称，该模板新建安全组，安全组规则请参考部署指南进行配置。取值范围：1-64个字符，支持数字、字母、_(下划线)、-（中划线）、.（点）。默认为deploy-a-highly-available-mongodb_demo"
  type        = string
  nullable    = "false"
  validation {
    condition     = length(regexall("^[\\w\\.-]{1,64}$", var.secgroup_name)) > 0
    error_message = "Invalid input. Please re-enter."
  }
}

variable "ecs_name" {
  default     = "deploy-a-highly-available-mongodb_demo"
  description = "弹性云服务器名称，不允许重名。取值范围：1-60个字符，支持字母、数字、下划线（_）、中划线（-）、英文句号（.）。默认为deploy-a-highly-available-mongodb_demo"
  type        = string
  nullable    = "false"
  validation {
    condition     = length(regexall("^[\\w\\.-]{1,60}$", var.ecs_name)) > 0
    error_message = "Invalid input. Please re-enter."
  }
}

variable "ecs_flavor" {
  default     = "s6.medium.2"
  description = "弹性云服务器规格,其他规格参考部署指南配置。默认s6.medium.2（s6|1vCPUs|2GiB）。"
  type        = string
  nullable    = "false"
  validation {
    condition     = length(regexall("^([a-z][a-z0-9]{0,3}\\.)(small\\.|medium\\.|(x||[1-9][0-9]{0,1}x)large\\.)[1-9][0-9]{0,1}$", var.ecs_flavor)) > 0
    error_message = "Invalid input. Please re-enter."
  }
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
  description = "指定系统盘大小，以GB为单位，取值范围为40～1024，不支持缩盘。默认为40。"
  type        = "number"
  nullable    = "false"
  validation {
    condition     = length(regexall("^([4-9]\\d|[1-9]\\d{2}|10[0-1][0-9]|102[0-4])$", var.system_disk_size)) > 0
    error_message = "Invalid input, please re-enter."
  }
}

variable "data_disk_size" {
  default     = 100
  description = "指定数据盘大小，以GB为单位，取值范围为10～32768。默认为100。"
  type        = "number"
  nullable    = "false"
  validation {
    condition     = length(regexall("^([1-9]\\d{1,3}|[1-2]\\d{4}|3[0-1]\\d{3}|32[0-6]\\d{2}|327[0-5]\\d|3276[0-8])$", var.data_disk_size)) > 0
    error_message = "Invalid input, please re-enter."
  }
}

variable "charging_mode" {
  default     = "postPaid"
  description = "计费模式，默认自动扣费，取值为prePaid（包年包月）或postPaid（按需计费），默认为postPaid。"
  type        = string
  nullable    = "false"
  validation {
    condition     = contains(["postPaid", "prePaid"], var.charging_mode)
    error_message = "Invalid input, please re-enter."
  }
}

variable "charging_unit" {
  default     = "month"
  description = "包年包月。有效值为“year”或“month”。当charging_mode（计费模式）为prePaid时，此选项为必填项。默认为month。"
  type        = string
  nullable    = "false"
  validation {
    condition     = contains(["month", "year"], var.charging_unit)
    error_message = "Invalid input, please re-enter."
  }
}

variable "charging_period" {
  default     = 1
  description = "包年包月时长，当charging_unit取值为“year”,取值范围为1～3;取值为“month”,取值范围为1～9。当charging_mode（计费模式）为prePaid时，此选项为必填项。默认为1。"
  type        = "number"
  nullable    = "false"
  validation {
    condition     = length(regexall("^[1-9]$", var.charging_period)) > 0
    error_message = "Invalid input, please re-enter."
  }
}

variable "eip_bandwidth_size" {
  default     = 5
  description = "弹性公网IP带宽大小，该模板采用按带宽计费。取值范围为1～2000Mbit/s。默认值为5Mbit/s"
  type        = "number"
  nullable    = "false"
  validation {
    condition     = length(regexall("^(1[0-9]{3}|[1-9][0-9]{0,2}|2000)$", var.eip_bandwidth_size)) > 0
    error_message = "Invalid input. Please re-enter."
  }
}

variable "mongodb_password" {
  default     = ""
  description = "MongoDB数据库root用户密码，创建完成后，如若修改密码，请参考部署指南修改密码。取值范围为长度为4-12位，密码至少包含大写字母、小写字母、数字和特殊字符中（@%^-=）的三种"
  type        = string
  nullable    = "false"
  sensitive   = "true"
}

output "验证MongoDB" {
  value = "部署成功,请参考部署指南中的开始使用进行验证."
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
  description       = "允许ping程序册数弹性云服务器的连通性"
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
  remote_ip_prefix  = "172.16.0.0/24"
  security_group_id = huaweicloud_networking_secgroup.secgroup.id
}

resource "huaweicloud_networking_secgroup_rule" "allow_all" {
  description       = "MongoDB服务的网络端口"
  direction         = "ingress"
  ethertype         = "IPv4"
  ports             = 27017
  protocol          = "tcp"
  remote_ip_prefix  = "0.0.0.0/0"
  security_group_id = huaweicloud_networking_secgroup.secgroup.id
}

resource "huaweicloud_compute_instance" "secondary01" {
  name               = "${var.ecs_name}_secondary01"
  image_id           = data.huaweicloud_images_image.CentOS.id
  flavor_id          = var.ecs_flavor
  security_group_ids = [huaweicloud_networking_secgroup.secgroup.id]
  availability_zone  = data.huaweicloud_availability_zones.availability_zones.names[0]
  system_disk_type   = "SAS"
  system_disk_size   = var.system_disk_size
  charging_mode      = var.charging_mode
  period_unit        = var.charging_unit
  period             = var.charging_period
  admin_pass         = var.ecs_password
  data_disks {
    size = var.data_disk_size
    type = "GPSSD"
  }
  delete_disks_on_termination = true
  network {
    fixed_ip_v4 = "172.16.0.10"
    uuid        = huaweicloud_vpc_subnet.subnet.id
  }
  user_data = <<-EOT
#!/bin/bash
echo 'root:${var.ecs_password}'|chpasswd
wget -P /tmp/ https://documentation-samples-4.obs.ap-southeast-3.myhuaweicloud.com/solution-as-code-moudle/deploy-a-highly-available-mongodb/userdata/install_secondary_db01.sh
chmod 744 /tmp/install_secondary_db01.sh
sh /tmp/install_secondary_db01.sh ${var.mongodb_password}
rm -rf /tmp/install_secondary_db01.sh
  EOT
}

resource "huaweicloud_compute_instance" "secondary02" {
  depends_on         = ["huaweicloud_compute_instance.secondary01"]
  name               = "${var.ecs_name}_secondary02"
  image_id           = data.huaweicloud_images_image.CentOS.id
  flavor_id          = var.ecs_flavor
  security_group_ids = [huaweicloud_networking_secgroup.secgroup.id]
  availability_zone  = data.huaweicloud_availability_zones.availability_zones.names[1]
  system_disk_type   = "SAS"
  system_disk_size   = var.system_disk_size
  charging_mode      = var.charging_mode
  period_unit        = var.charging_unit
  period             = var.charging_period
  admin_pass         = var.ecs_password
  data_disks {
    size = var.data_disk_size
    type = "GPSSD"
  }
  delete_disks_on_termination = true
  network {
    fixed_ip_v4 = "172.16.0.11"
    uuid        = huaweicloud_vpc_subnet.subnet.id
  }
  user_data = <<-EOT
#!/bin/bash
echo 'root:${var.ecs_password}'|chpasswd
wget -P /tmp/ https://documentation-samples-4.obs.ap-southeast-3.myhuaweicloud.com/solution-as-code-moudle/deploy-a-highly-available-mongodb/userdata/install_secondary_db02.sh
chmod 744 /tmp/install_secondary_db02.sh
sh /tmp/install_secondary_db02.sh ${var.mongodb_password} ${var.ecs_password}
rm -rf /tmp/install_secondary_db02.sh
  EOT
}

resource "huaweicloud_compute_instance" "primary" {
  depends_on         = ["huaweicloud_compute_instance.secondary01", "huaweicloud_compute_instance.secondary02"]
  name               = "${var.ecs_name}_primary"
  image_id           = data.huaweicloud_images_image.CentOS.id
  flavor_id          = var.ecs_flavor
  security_group_ids = [huaweicloud_networking_secgroup.secgroup.id]
  availability_zone  = data.huaweicloud_availability_zones.availability_zones.names[2]
  system_disk_type   = "SAS"
  system_disk_size   = var.system_disk_size
  charging_mode      = var.charging_mode
  period_unit        = var.charging_unit
  period             = var.charging_period
  admin_pass         = var.ecs_password
  data_disks {
    size = var.data_disk_size
    type = "GPSSD"
  }
  delete_disks_on_termination = true
  network {
    fixed_ip_v4 = "172.16.0.12"
    uuid        = huaweicloud_vpc_subnet.subnet.id
  }
  user_data = <<-EOT
#!/bin/bash
echo 'root:${var.ecs_password}'|chpasswd
wget -P /tmp/ https://documentation-samples-4.obs.ap-southeast-3.myhuaweicloud.com/solution-as-code-moudle/deploy-a-highly-available-mongodb/userdata/install_primary_db.sh
chmod 744 /tmp/install_primary_db.sh
sh /tmp/install_primary_db.sh ${var.mongodb_password} ${var.ecs_password}
rm -rf /tmp/install_primary_db.sh
  EOT
}

resource "huaweicloud_vpc_eip" "myeip" {
  bandwidth {
    charge_mode = "bandwidth"
    name        = "${var.ecs_name}_eip"
    share_type  = "PER"
    size        = var.eip_bandwidth_size
  }
  charging_mode = var.charging_mode
  period_unit   = var.charging_unit
  period        = var.charging_period
  publicip {
    type = "5_bgp"
  }
}

resource "huaweicloud_nat_gateway" "nat" {
  name        = "${var.ecs_name}_nat"
  description = "test for terraform"
  spec        = "1"
  vpc_id      = huaweicloud_vpc.vpc.id
  subnet_id   = huaweicloud_vpc_subnet.subnet.id
}

resource "huaweicloud_nat_snat_rule" "snat_1" {
  nat_gateway_id = huaweicloud_nat_gateway.nat.id
  floating_ip_id = huaweicloud_vpc_eip.myeip.id
  subnet_id      = huaweicloud_vpc_subnet.subnet.id
}

