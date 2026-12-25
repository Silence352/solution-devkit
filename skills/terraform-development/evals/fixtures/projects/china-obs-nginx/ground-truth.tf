terraform {
  required_providers {
    huaweicloud = {
      source  = "huawei.com/provider/huaweicloud"
      version = "1.57.0"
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
  default     = "accessing-obs-through-nginx-demo"
  description = "虚拟私有云名称，该模板新建VPC，不允许重名。取值范围：1-55个字符，支持数字、字母、中文、_(下划线)、-（中划线）、.（点）。默认为accessing-obs-through-nginx-demo。"
  type        = string
  nullable    = "false"
}

variable "secgroup_name" {
  default     = "accessing-obs-through-nginx-demo"
  description = "安全组名称，该模板新建安全组，安全组规则请参考部署指南进行配置。取值范围：1-64个字符，支持数字、字母、中文、_(下划线)、-（中划线）、.（点）。默认为accessing-obs-through-nginx-demo。"
  type        = string
  nullable    = "false"
}

variable "ecs_name" {
  default     = "accessing-obs-through-nginx-demo"
  description = "云服务器名称，不允许重名。取值范围：1-60个字符，支持字母、数字、中文、下划线（_）、中划线（-）、英文句号（.）。默认为accessing-obs-through-nginx-demo。"
  type        = string
  nullable    = "false"
}

variable "ecs_flavor" {
  default     = "x1.1u.2g"
  description = "云服务器实例规格，支持弹性云服务器 ECS及华为云Flexus 云服务器X实例。Flexus 云服务器X实例规格ID命名规则为x1.?u.?g，例如2vCPUs4GiB规格ID为x1.2u.4g，具体华为云Flexus 云服务器X实例规格请参考控制台。弹性云服务器 ECS规格请参考部署指南配置。默认x1.1u.2g。"
  type        = string
  nullable    = "false"
  validation {
    condition     = length(regexall("^([a-z][a-z0-9]{0,3}\\.)(x||[1-9][0-9]{0,1}x)large\\.[1-9][0-9]{0,1}$|^x1.([1-9]|1[0-6])u.([1-9][0-9]{0,1}|1[0-2][0-8])g$", var.ecs_flavor)) > 0
    error_message = "Invalid input. Please re-enter."
  }
}

variable "ecs_password" {
  default     = ""
  description = "云服务器初始密码，创建完成后，请参考部署指南登录ECS控制台修改密码。取值范围：长度为8-26位，密码至少必须包含大写字母、小写字母、数字和特殊字符（!@$%^-_=+[{}]:,./?）中的三种，密码不能包含用户名或用户名的逆序。管理员帐户为root。"
  type        = string
  nullable    = "false"
  sensitive   = "true"
}

variable "charging_mode" {
  default     = "postPaid"
  description = "计费模式，默认自动扣费，取值为prePaid（包年包月）或postPaid（按需计费），默认postPaid。"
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
  description = "包年包月时长，当charging_unit取值为“year”,取值范围为1-3;取值为“month”,取值范围为1-9。当charging_mode（计费模式）为prePaid时，此选项为必填项。默认为1。"
  type        = "number"
  nullable    = "false"
  validation {
    condition     = length(regexall("^[1-9]$", var.charging_period)) > 0
    error_message = "Invalid input, please re-enter."
  }
}

variable "bandwidth_size" {
  default     = 5
  description = "弹性公网带宽大小，该模板计费方式为按带宽计费。取值范围：1-2,000Mbit/s。默认5Mbit/s。"
  type        = "number"
  nullable    = "false"
  validation {
    condition     = length(regexall("^([1-9]|[1-9]\\d{1,2}|1\\d{3}|2000)$", var.bandwidth_size)) > 0
    error_message = "Invalid input, please re-enter."
  }
}

variable "obs_name" {
  default     = ""
  description = "被代理的对象存储服务 OBS名称。取值范围：3-63个字符，支持小写字母、数字、-（中划线）和.（英文句号）。"
  type        = string
  nullable    = "false"
  validation {
    condition     = length(regexall("^[a-z0-9][a-z0-9\\.-]{2,62}$", var.obs_name)) > 0
    error_message = "Invalid input. Please re-enter."
  }
}

data "huaweicloud_availability_zones" "availability_zones" {
}

data "huaweicloud_images_image" "CentOS" {
  most_recent = true
  name        = "CentOS 7.6 64bit"
  visibility  = "public"
}

resource "huaweicloud_vpc" "vpc" {
  name = "${var.vpc_name}-vpc"
  cidr = "172.16.0.0/24"
}

resource "huaweicloud_vpc_subnet" "subnet" {
  name       = "${var.vpc_name}-subnet"
  cidr       = huaweicloud_vpc.vpc.cidr
  vpc_id     = huaweicloud_vpc.vpc.id
  gateway_ip = "172.16.0.1"
}

resource "huaweicloud_networking_secgroup" "security_group" {
  name = var.secgroup_name
}

resource "huaweicloud_networking_secgroup_rule" "allow_ping" {
  description       = "允许ping程序测试弹性云服务器的连通性"
  direction         = "ingress"
  ethertype         = "IPv4"
  protocol          = "icmp"
  remote_ip_prefix  = "0.0.0.0/0"
  security_group_id = huaweicloud_networking_secgroup.security_group.id
}

resource "huaweicloud_networking_secgroup_rule" "allow_all" {
  description       = "nginx服务器网络端口"
  direction         = "ingress"
  ethertype         = "IPv4"
  ports             = 80
  protocol          = "tcp"
  remote_ip_prefix  = "0.0.0.0/0"
  security_group_id = huaweicloud_networking_secgroup.security_group.id
}

resource "huaweicloud_vpc_eip" "eip" {
  name = "${var.vpc_name}-eip"
  bandwidth {
    name        = "${var.vpc_name}-bandwith"
    share_type  = "PER"
    size        = var.bandwidth_size
    charge_mode = "bandwidth"
  }
  publicip {
    type = "5_bgp"
  }
  charging_mode = var.charging_mode
  period_unit   = var.charging_unit
  period        = var.charging_period
}

resource "huaweicloud_compute_instance" "instance" {
  name               = "${var.ecs_name}_ecs"
  image_id           = data.huaweicloud_images_image.CentOS.id
  flavor_id          = var.ecs_flavor
  security_group_ids = ["${huaweicloud_networking_secgroup.security_group.id}"]
  availability_zone  = data.huaweicloud_availability_zones.availability_zones.names[0]
  system_disk_type   = "SAS"
  system_disk_size   = 100
  charging_mode      = var.charging_mode
  period_unit        = var.charging_unit
  period             = var.charging_period
  admin_pass         = var.ecs_password
  eip_id             = huaweicloud_vpc_eip.eip.id
  network {
    uuid = huaweicloud_vpc_subnet.subnet.id
  }
  user_data = <<-EOT
#!/bin/bash
echo 'root:${var.ecs_password}' | chpasswd
wget -P /tmp/ https://documentation-samples.obs.cn-north-4.myhuaweicloud.com/solution-as-code-publicbucket/solution-as-code-moudle/accessing-obs-through-nginx/userdata/install_nginx.sh
chmod 744 /tmp/install_nginx.sh
sh /tmp/install_nginx.sh ${huaweicloud_vpc_eip.eip.address} https://${var.obs_name}.obs.cn-north-4.myhuaweicloud.com
rm -rf /tmp/install_nginx.sh
  EOT
}

