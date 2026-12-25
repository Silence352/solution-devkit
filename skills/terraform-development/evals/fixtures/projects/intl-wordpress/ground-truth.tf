terraform {
  required_providers {
    huaweicloud = {
      source  = "huawei.com/provider/huaweicloud"
      version = ">=1.42.0"
    }
  }
}

provider "huaweicloud" {
  cloud = "myhuaweicloud.com"
  endpoints {
    iam = "iam.tr-west-1.myhuaweicloud.com"
    dns = "dns.tr-west-1.myhuaweicloud.com"
    bss = "bss-intl.myhuaweicloud.com"
  }
  insecure = true
  region   = "tr-west-1"
  auth_url = "https://iam.tr-west-1.myhuaweicloud.com/v3"
}

variable "vpc_name" {
  default     = "build-a-personal-website-based-on-wordpress_demo"
  description = "虚拟私有云名称，该模板新建VPC，不允许重名。取值范围：1-57个字符，支持数字、字母、中文、_(下划线)、-（中划线）、.（点）。默认为build-a-personal-website-based-on-wordpress_demo"
  type        = string
  nullable    = "false"
}

variable "secgroup_name" {
  default     = "build-a-personal-website-based-on-wordpress_demo"
  description = "安全组名称，该模板新建安全组，安全组规则请参考部署指南进行配置。取值范围：1-64个字符，支持数字、字母、中文、_(下划线)、-（中划线）、.（点）。默认为build-a-personal-website-based-on-wordpress_demo"
  type        = string
  nullable    = "false"
}

variable "eip_traffic_size" {
  default     = 300
  description = "弹性公网IP带宽大小，该模板采用流量计费。取值范围为1～300Mbit/s。默认值为300Mbit/s"
  type        = "number"
  nullable    = "false"
  validation {
    condition     = length(regexall("^([1-9]|[1-9]\\d|1\\d{2}|2[0-9]{2}|300)$", var.eip_traffic_size)) > 0
    error_message = "Invalid input, please re-enter."
  }
}

variable "ecs_name" {
  default     = "build-a-personal-website-based-on-wordpress_demo"
  description = "弹性云服务器名称，不允许重名，命名方式：{ecs_name}_ecs。取值范围：1-60个字符，支持字母、数字、中文、下划线（_）、中划线（-）、英文句号（.）。默认为build-a-personal-website-based-on-wordpress_demo"
  type        = string
  nullable    = "false"
}

variable "ecs_flavor" {
  default     = "t6.medium.2"
  description = "弹性云服务器规格，其他规格请参考部署指南。默认t6.medium.2（t6|1vCPUs|2GiB）。"
  type        = string
  nullable    = "false"
  validation {
    condition     = length(regexall("^([a-z][a-z0-9]{0,3}\\.)(small\\.|medium\\.|(x||[1-9][0-9]{0,1}x)large\\.)[1-9][0-9]{0,1}$", var.ecs_flavor)) > 0
    error_message = "Invalid input. Please re-enter."
  }
}

variable "ecs_password" {
  default     = ""
  description = "弹性云服务器初始密码，创建完成后，请参考部署指南登录ECS控制台修改密码。取值范围：长度为8-26位，密码至少必须包含大写字母、小写字母、数字和特殊字符（!@$%^-_=+[{}]:,./?）中的三种，密码不能包含用户名或用户名的逆序。管理员帐户为root。例如：Huawei@123。"
  type        = string
  nullable    = "false"
  sensitive   = true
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
  default     = 250
  description = "指定数据盘大小，以GB为单位，取值范围为10～32768。默认为250。"
  type        = "number"
  nullable    = "false"
  validation {
    condition     = length(regexall("^(1[0-9]|[2-9][0-9]|[1-9][0-9]{2,3}|[1-2][0-9]{4}|3[0-1][0-9]{3}|32[0-6][0-9]{2}|327[0-5][0-9]|3276[0-8])$", var.data_disk_size)) > 0
    error_message = "Invalid input, please re-enter."
  }
}

variable "charging_mode" {
  default     = "prePaid"
  description = "计费模式，默认自动扣费，取值为prePaid（包年包月）或postPaid（按需计费），默认prePaid。"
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

variable "mysql_password" {
  default     = ""
  description = "MySQL数据库的root账户初始密码，创建完成后，请参考部署指南修改密码。取值范围：长度为8-12位，密码必须包含大写字母、小写字母、数字和特殊字符（@%^-=）。例如：Huawei@123。"
  type        = string
  nullable    = "false"
  sensitive   = true
}

variable "database_username" {
  default     = "wordpressuser"
  description = "MySQL数据库的database用户名。取值范围：长度为8-16位，用户名只包含字母或者包含字母和数字的组合，默认值为wordpressuser。"
  type        = string
  nullable    = "false"
  validation {
    condition     = length(regexall("^[a-zA-Z0-9]{8,16}$", var.database_username)) > 0
    error_message = "Invalid input, please re-enter."
  }
}

variable "database_password" {
  default     = ""
  description = "MySQL数据库的database用户密码，创建完成后，请参考部署指南修改密码。取值范围：长度为8-12位，密码必须包含大写字母、小写字母、数字和特殊字符（@%^-=）。例如：Huawei@123。"
  type        = string
  nullable    = "false"
  sensitive   = true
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
  remote_ip_prefix  = "172.16.0.0/24"
  security_group_id = huaweicloud_networking_secgroup.secgroup.id
}

resource "huaweicloud_networking_secgroup_rule" "allow_all" {
  description       = "wordpress站点的网络端口"
  direction         = "ingress"
  ethertype         = "IPv4"
  ports             = 80
  protocol          = "tcp"
  remote_ip_prefix  = "0.0.0.0/0"
  security_group_id = huaweicloud_networking_secgroup.secgroup.id
}

resource "huaweicloud_vpc_eip" "myeip" {
  bandwidth {
    charge_mode = "traffic"
    name        = "${var.ecs_name}_eip"
    share_type  = "PER"
    size        = var.eip_traffic_size
  }
  publicip {
    type = "5_bgp"
  }
  charging_mode = "postPaid"
}

resource "huaweicloud_compute_instance" "instance" {
  name               = "${var.ecs_name}_ecs"
  image_id           = data.huaweicloud_images_image.CentOS.id
  flavor_id          = var.ecs_flavor
  security_group_ids = ["${huaweicloud_networking_secgroup.secgroup.id}"]
  availability_zone  = data.huaweicloud_availability_zones.availability_zones.names[0]
  system_disk_type   = "GPSSD"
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
  eip_id    = huaweicloud_vpc_eip.myeip.id
  user_data = <<-EOT
#!/bin/bash
echo 'root:${var.ecs_password}'|chpasswd
wget -P /tmp/ https://documentation-samples.obs.cn-north-4.myhuaweicloud.com/solution-as-code-publicbucket/solution-as-code-moudle/build-a-personal-website-based-on-wordpress/userdata/install_wordpress.sh
chmod 744 /tmp/install_wordpress.sh
sh /tmp/install_wordpress.sh ${var.mysql_password} ${var.database_username} ${var.database_password}
rm -rf /tmp/install_wordpress.sh
  EOT
}

output "登录wordpress" {
  value = "部署成功后，脚本开始执行，耐心等待大约20-30分钟左右（受网络波动影响）。请在浏览器输入网址：http://${huaweicloud_vpc_eip.myeip.address}/wordpress，即可访问网站"
}

