terraform {
  required_providers {
    huaweicloud = {
      source  = "huawei.com/provider/huaweicloud"
      version = "1.56.0"
    }
  }
}

provider "huaweicloud" {
  cloud = "myhuaweicloud.com"
  endpoints {
    iam = "iam.ap-southeast-1.myhuaweicloud.com"
    dns = "dns.ap-southeast-1.myhuaweicloud.com"
    bss = "bss-intl.myhuaweicloud.com"
  }
  insecure = true
  region   = "ap-southeast-1"
  auth_url = "https://iam.ap-southeast-1.myhuaweicloud.com/v3"
}

variable "vpc_name" {
  default     = "building-a-deepseek-inference-system-demo"
  description = "Virtual Private Cloud (VPC) name. This template uses a newly created VPC and the VPC name must be unique. It can contain 1 to 54 characters, including only letters, digits, underscores (_), hyphens (-), and periods (.). The default value is building-a-deepseek-inference-system-demo. "
  type        = string
  nullable    = false
}

variable "security_group_name" {
  default     = "building-a-deepseek-inference-system-demo"
  description = "Security group name. This template uses a newly created security group. For details about how to configure security group rules, refer to the deployment guide. It can contain 1 to 64 characters, including only letters, digits, underscores (_), hyphens (-), and periods (.). The default value is building-a-deepseek-inference-system-demo."
  type        = string
  nullable    = false
}

variable "ecs_name" {
  default     = "building-a-deepseek-Inference-system-demo"
  description = "Cloud server name, which must be unique. It consists of 1 to 64 characters and can include letters, digits, underscores (_), hyphens (-), and periods (.). Default value: building-a-deepseek-inference-system-demo. "
  type        = string
  nullable    = false
}

variable "distilled_model" {
  default     = "DeepSeek-R1-Distill-Qwen-1.5B"
  description = "DeepSeek-R1-Distill model. Supports Qwen-1.5B, Qwen-7B, Llama-8B. Default is Qwen-1.5B."
  type        = string
  nullable    = false
  validation {
    condition     = contains(["DeepSeek-R1-Distill-Qwen-1.5B", "DeepSeek-R1-Distill-Qwen-7B", "DeepSeek-R1-Distill-Llama-8B"], var.distilled_model)
    error_message = "Invalid input, please re-enter."
  }
}

variable "ecs_flavor" {
  default     = "x1.4u.4g"
  description = "Cloud Server Instance Specifications: For 1.5b model, it is recommended to use x1.4u.4g or higher; for 7b and 8b models, it is recommended to use x1.16u.16g or higher. Default: x1.4u.4g."
  type        = string
  nullable    = false
  validation {
    condition     = length(regexall("^([a-z][a-z0-9]{0,3}\\.)(x||[1-9][0-9]{0,1}x)large\\.[1-9][0-9]{0,1}$|^x1.([1-9]|1[0-6])u.([1-9][0-9]{0,1}|1[0-2][0-8])g$", var.ecs_flavor)) > 0
    error_message = "Invalid input. Please re-enter."
  }
}

variable "ecs_password" {
  default     = ""
  description = "Initial password of the cloud server. It consists of 8 to 26 characters and must contain at least three of the following character types: uppercase letters, lowercase letters, digits, and special characters (!@$%^-_=+[{}]:,./?). The password cannot contain the username or the username spelled backwards. The administrator account is root. "
  type        = string
  nullable    = false
  sensitive   = true
}

variable "system_disk_size" {
  default     = 40
  description = "System disk size of the cloud server. The default disk type is General Purpose SSD, and the unit is GB. The system disk can only be increased. The default value is 40. Value range: 40-1,024."
  type        = "number"
  nullable    = false
  validation {
    condition     = length(regexall("^([4-9][0-9]|[1-9][0-9]{2}|10[01][0-9]|102[0-4]|1024)$", var.system_disk_size)) > 0
    error_message = "Invalid input. Please re-enter."
  }
}

variable "charging_mode" {
  default     = "postPaid"
  description = "Billing mode. By default, expenses are automatically deducted. The value can be postPaid (pay-per-use) or prePaid (yearly/monthly). The default value is postPaid. "
  type        = string
  nullable    = false
  validation {
    condition     = contains(["postPaid", "prePaid"], var.charging_mode)
    error_message = "Invalid input, please re-enter."
  }
}

variable "charging_unit" {
  default     = "month"
  description = "Subscription period type. This parameter is valid only when the charging_mode is set to prePaid (yearly/monthly). The value can be month or year. The default value is month. "
  type        = string
  nullable    = false
  validation {
    condition     = contains(["month", "year"], var.charging_unit)
    error_message = "Invalid input, please re-enter."
  }
}

variable "charging_period" {
  default     = 1
  description = "Subscription period. This parameter is valid only when charging_mode is set to prePaid (yearly/monthly). The default value is 1. Value range: 1-9 (charging_unit set to month); 1-3 (charging_unit set to year)."
  type        = "number"
  nullable    = false
  validation {
    condition     = length(regexall("^[1-9]$", var.charging_period)) > 0
    error_message = "Invalid input, please re-enter."
  }
}

data "huaweicloud_images_image" "Ubuntu" {
  most_recent = true
  name        = "Ubuntu 22.04 server 64bit"
  visibility  = "public"
}

resource "huaweicloud_vpc" "vpc" {
  name = var.vpc_name
  cidr = "172.16.0.0/16"
}

resource "huaweicloud_vpc_subnet" "subnet" {
  name       = "${var.vpc_name}-subnet"
  cidr       = "172.16.1.0/24"
  gateway_ip = "172.16.1.1"
  vpc_id     = huaweicloud_vpc.vpc.id
}

resource "huaweicloud_networking_secgroup" "secgroup" {
  name = var.security_group_name
}

resource "huaweicloud_networking_secgroup_rule" "allow_ping" {
  security_group_id = huaweicloud_networking_secgroup.secgroup.id
  description       = "Allow the ping command to test the connectivity of the Flexus Cloud Server X instance"
  direction         = "ingress"
  ethertype         = "IPv4"
  protocol          = "icmp"
  remote_ip_prefix  = "0.0.0.0/0"
}

resource "huaweicloud_networking_secgroup_rule" "cloud_shell" {
  security_group_id = huaweicloud_networking_secgroup.secgroup.id
  description       = "Cloud Shell Default Port, Logging into the Deepseek-R1 Application Server via Cloud Shell"
  direction         = "ingress"
  ethertype         = "IPv4"
  protocol          = "tcp"
  ports             = 22
  remote_ip_prefix  = "119.8.43.48/32"
}

resource "huaweicloud_networking_secgroup_rule" "ollama" {
  security_group_id = huaweicloud_networking_secgroup.secgroup.id
  description       = "Default port for Ollama API"
  direction         = "ingress"
  ethertype         = "IPv4"
  protocol          = "tcp"
  ports             = 11434
  remote_ip_prefix  = "0.0.0.0/0"
}

resource "huaweicloud_vpc_eip" "vpc_eip" {
  name = "${var.vpc_name}-eip"
  bandwidth {
    name        = "${var.vpc_name}-bandwidth"
    share_type  = "PER"
    size        = 300
    charge_mode = "traffic"
  }
  publicip {
    type = "5_bgp"
  }
  charging_mode = "postPaid"
}

resource "huaweicloud_compute_instance" "compute_instance" {
  name                        = var.ecs_name
  image_id                    = data.huaweicloud_images_image.Ubuntu.id
  flavor_id                   = var.ecs_flavor
  security_group_ids          = ["${huaweicloud_networking_secgroup.secgroup.id}"]
  system_disk_type            = "GPSSD"
  system_disk_size            = var.system_disk_size
  admin_pass                  = var.ecs_password
  delete_disks_on_termination = true
  network {
    uuid = huaweicloud_vpc_subnet.subnet.id
  }
  agent_list    = "hss,ces"
  eip_id        = huaweicloud_vpc_eip.vpc_eip.id
  charging_mode = var.charging_mode
  period_unit   = var.charging_unit
  period        = var.charging_period
  tags {
    app = "DeepSeek"
  }
  user_data = <<-EOT
#!/bin/bash
echo 'root:${var.ecs_password}' | chpasswd
wget -P /home/ https://documentation-samples-5.obs.ap-southeast-1.myhuaweicloud.com/solution-as-code-publicbucket/solution-as-code-module/building-a-deepseek-inference-system/userdata/install_deepseek.sh
chmod +x /home/install_deepseek.sh
bash /home/install_deepseek.sh ${local.parameter_quantity} &> /home/install_deepseek.log
rm -rf /home/install_deepseek.sh
  EOT
}

