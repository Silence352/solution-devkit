terraform {
  required_providers {
    huaweicloud = {
      source  = "huawei.com/provider/huaweicloud"
      version = "1.73.1"
    }
  }
}

provider "huaweicloud" {
  cloud = "myhuaweicloud.com"
  endpoints {
    iam = "iam.me-east-1.myhuaweicloud.com"
    dns = "dns.ame-east-1.myhuaweicloud.com"
    bss = "bss-intl.myhuaweicloud.com"
  }
  insecure = true
  region   = "me-east-1"
  auth_url = "https://iam.me-east-1.myhuaweicloud.com/v3"
}

variable "solution_name" {
  default     = "intelligent-data-insight"
  description = "Solution name: 4-64 characters, supports lowercase letters, numbers, and hyphens; must start with a lowercase letter and cannot end with a hyphen.Default:intelligent-data-insight."
  type        = string
  nullable    = false
  validation {
    condition     = length(regexall("^[a-z][a-z0-9-]{2,62}[a-z0-9]$", var.solution_name)) > 0
    error_message = "Invalid input. Please re-enter."
  }
}

variable "sqlbot_ecs_flavor" {
  default     = "x1.8u.16g"
  description = "Cloud server instance specification.The naming rule for Flexus Cloud Server X instance specification IDs is x1.?u.?g. For example, the specification ID for 2vCPUs4GiB is x1.2u.4g. For specific Huawei Cloud Flexus Cloud Server X instance specifications, please refer to the console. For Elastic Cloud Server (ECS) specifications, please refer to the deployment guide for configuration.Default:x1.8u.16g."
  type        = string
  nullable    = false
  validation {
    condition     = length(regexall("^([a-z][a-z0-9]{0,3}\\.)(x||[1-9][0-9]{0,1}x)large\\.[1-9][0-9]{0,1}$|^x1.([1-9]|1[0-6])u.([1-9][0-9]{0,1}|1[0-2][0-8])g$", var.sqlbot_ecs_flavor)) > 0
    error_message = "Invalid input. Please re-enter."
  }
}

variable "sqlbot_ecs_password" {
  default     = ""
  description = "Cloud server password. Length: 8-26 characters. The password must contain at least three of the following four types: uppercase letters, lowercase letters, digits, and special characters (!@$%^-_=+[{}]:,./?). The default administrator account is root."
  type        = string
  nullable    = false
  sensitive   = true
}

variable "sqlbot_system_disk_size" {
  default     = 100
  description = "System disk size(GB). The disk type defaults to High I/O.Value range: 40-1,024. Disk shrinking is not supported. Default: 100"
  type        = "number"
  nullable    = false
  validation {
    condition     = length(regexall("^([4-9][0-9]|[1-9][0-9]{2}|10[01][0-9]|102[0-4]|1024)$", var.sqlbot_system_disk_size)) > 0
    error_message = "Invalid input. Please re-enter."
  }
}

variable "sqlbot_eip_size" {
  default     = 300
  description = "Elastic IP bandwidth (Mbit/s), billed by traffic, value range: 1-300. Default: 300."
  type        = "number"
  nullable    = false
  validation {
    condition     = length(regexall("^([1-9][0-9]{0,1}|[1-2][0-9]{2}|300)$", var.sqlbot_eip_size)) > 0
    error_message = "Invalid input. Please re-enter."
  }
}

variable "charging_mode" {
  default     = "postPaid"
  description = "Billing mode: postPaid (pay-as-you-go)or prePaid (yearly/monthly).Default: postPaid."
  type        = string
  nullable    = false
  validation {
    condition     = contains(["postPaid", "prePaid"], var.charging_mode)
    error_message = "Invalid input, please re-enter."
  }
}

variable "charging_unit" {
  default     = "month"
  description = "Subscription period type: month or year, effective only in prePaid mode.Default: month."
  type        = string
  nullable    = false
  validation {
    condition     = contains(["month", "year"], var.charging_unit)
    error_message = "Invalid input, please re-enter."
  }
}

variable "charging_period" {
  default     = 1
  description = "Subscription period: 1-9 (months) or 1-3 (years), effective only in prePaid mode."
  type        = "number"
  nullable    = false
  validation {
    condition     = length(regexall("^[1-9]$", var.charging_period)) > 0
    error_message = "The subscription period must be between 1 and 9; if you select annual billing, please enter a value between 1 and 3."
  }
}

data "huaweicloud_availability_zones" "az" {
}

data "huaweicloud_images_image" "image" {
  most_recent = true
  name        = "Ubuntu 22.04 server 64bit"
  visibility  = "public"
}

resource "huaweicloud_vpc" "vpc" {
  cidr = "192.168.0.0/16"
  name = "${var.solution_name}-vpc"
}

resource "huaweicloud_vpc_subnet" "subnet" {
  cidr       = huaweicloud_vpc.vpc.cidr
  gateway_ip = "192.168.0.1"
  name       = "${var.solution_name}-subnet"
  vpc_id     = huaweicloud_vpc.vpc.id
}

resource "huaweicloud_networking_secgroup" "secgroup" {
  name = "${var.solution_name}-sg"
}

resource "huaweicloud_networking_secgroup_rule" "sqlbot_HTTP" {
  security_group_id = huaweicloud_networking_secgroup.secgroup.id
  description       = "HTTP protocol network port, allowing access to the SQLBOT application"
  direction         = "ingress"
  ethertype         = "IPv4"
  protocol          = "tcp"
  ports             = 80
  remote_ip_prefix  = "192.168.0.0/16"
}

resource "huaweicloud_networking_secgroup_rule" "sqlbot_HTTPS" {
  security_group_id = huaweicloud_networking_secgroup.secgroup.id
  description       = "HTTPS protocol network port, allowing access to the SQLBOT application"
  direction         = "ingress"
  ethertype         = "IPv4"
  protocol          = "tcp"
  ports             = 443
  remote_ip_prefix  = "192.168.0.0/16"
}

resource "huaweicloud_networking_secgroup_rule" "allow_ssh_linux" {
  description       = "Cloud Shell default port, used to log in to the server via Cloud Shell"
  direction         = "ingress"
  ethertype         = "IPv4"
  ports             = 22
  protocol          = "tcp"
  remote_ip_prefix  = "192.168.0.0/16"
  security_group_id = huaweicloud_networking_secgroup.secgroup.id
}

resource "huaweicloud_networking_secgroup_rule" "allow_connect_sqlbot" {
  description       = "Allow access to the SQLBot application"
  direction         = "ingress"
  ethertype         = "IPv4"
  ports             = 8000
  protocol          = "tcp"
  remote_ip_prefix  = "192.168.0.0/16"
  security_group_id = huaweicloud_networking_secgroup.secgroup.id
}

resource "huaweicloud_networking_secgroup_rule" "allow_mcp_connect" {
  description       = "Allow connection to SQLBot via the MCP service"
  direction         = "ingress"
  ethertype         = "IPv4"
  ports             = 8001
  protocol          = "tcp"
  remote_ip_prefix  = "192.168.0.0/16"
  security_group_id = huaweicloud_networking_secgroup.secgroup.id
}

resource "huaweicloud_networking_secgroup_rule" "allow_ping" {
  description       = "Allow the ping program to test the connectivity of the Flexus Cloud Server X instance"
  direction         = "ingress"
  ethertype         = "IPv4"
  protocol          = "icmp"
  remote_ip_prefix  = "0.0.0.0/0"
  security_group_id = huaweicloud_networking_secgroup.secgroup.id
}

resource "huaweicloud_vpc_eip" "sqlbot_eip" {
  name = "${var.solution_name}-sqlbot-ecs-eip"
  bandwidth {
    name        = "${var.solution_name}-sqlbot-ecs-bandwidth"
    share_type  = "PER"
    size        = var.sqlbot_eip_size
    charge_mode = "traffic"
  }
  publicip {
    type = "5_bgp"
  }
  charging_mode = "postPaid"
}

resource "huaweicloud_compute_instance" "sqlbot_ecs" {
  name                        = "${var.solution_name}-sqlbot-ecs"
  image_id                    = data.huaweicloud_images_image.image.id
  flavor_id                   = var.sqlbot_ecs_flavor
  security_group_ids          = ["${huaweicloud_networking_secgroup.secgroup.id}"]
  system_disk_type            = "SAS"
  system_disk_size            = var.sqlbot_system_disk_size
  admin_pass                  = var.sqlbot_ecs_password
  delete_disks_on_termination = true
  network {
    uuid = huaweicloud_vpc_subnet.subnet.id
  }
  agent_list    = "hss,ces"
  eip_id        = huaweicloud_vpc_eip.sqlbot_eip.id
  charging_mode = var.charging_mode
  period_unit   = var.charging_unit
  period        = var.charging_period
  user_data     = <<-EOT
#!/bin/bash
echo 'root:${var.sqlbot_ecs_password}' | chpasswd
wget -P /root https://documentation-samples-4.obs.ap-southeast-3.myhuaweicloud.com/solution-as-code-moudle/quickly-implement-intelligent-data-querie-based-on-sqlbot/intl/userdata/install_sqlbot.sh
bash /root/install_sqlbot.sh ${huaweicloud_vpc_eip.sqlbot_eip.address} 
rm -rf /root/install_sqlbot.sh
  EOT
  tags {
    app = "_sac_sqlbot"
  }
}

output "Description" {
  value = "After the deployment is successful, enter the URL in your browser: http://${huaweicloud_vpc_eip.sqlbot_eip.address}:8000, The platform can be accessed."
}

