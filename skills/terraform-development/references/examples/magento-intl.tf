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
    iam = "iam.ap-southeast-3.myhuaweicloud.com"
    dns = "dns.ap-southeast-3.myhuaweicloud.com"
    bss = "bss-intl.myhuaweicloud.com"
  }
  enterprise_project_id = var.enterprise_project_id
  insecure              = true
  region                = "ap-southeast-3"
  auth_url              = "https://iam.ap-southeast-3.myhuaweicloud.com/v3"
}

variable "enterprise_project_id" {
  default     = "0"
  description = "Enterprise project ID. Refer to the deployment guide to find the ID. 0 indicates the default enterprise project. The default value is 0."
  type        = string
  nullable    = false
  validation {
    condition     = length(regexall("^[a-z0-9]{8}(-[a-z0-9]{4}){3}-[a-z0-9]{12}$|^0$", var.enterprise_project_id)) > 0
    error_message = "Invalid input. Please re-enter."
  }
}

variable "vpc_name" {
  default     = "magento-ecommerce-website-demo"
  description = "Virtual Private Cloud (VPC) name. This template uses a newly created VPC and the VPC name must be unique. It can contain 1 to 60 characters, including only letters, digits, underscores (_), hyphens (-), and periods (.). The default value is magento-ecommerce-website-demo."
  type        = string
  nullable    = false
}

variable "security_group_name" {
  default     = "magento-ecommerce-website-demo"
  description = "Security group name. This template uses a newly created security group. For details about how to configure security group rules, refer to the deployment guide. It can contain 1 to 64 characters, including only letters, digits, underscores (_), hyphens (-), and periods (.). The default value is magento-ecommerce-website-demo."
  type        = string
  nullable    = false
}

variable "eip_bandwidth_size" {
  default     = 5
  description = "Bandwidth size, in Mbit/s, of the EIP that is bound to the load balancer and is used to access the Magento website. The EIP is billed by bandwidth. The default value is 5. Value range: 1-2,000 。"
  type        = "number"
  nullable    = false
  validation {
    condition     = length(regexall("^([1-9]|[1-9]\\d{1,2}|1\\d{3}|2000)$", var.eip_bandwidth_size)) > 0
    error_message = "Invalid input, please re-enter."
  }
}

variable "rds_name" {
  default     = "magento-ecommerce-website-demo"
  description = "RDS instance name, which must be unique. The value can contain 4 to 64 characters, including only letters, digits, hyphens (-), and underscores (_). It must start with a letter. The default value is magento-ecommerce-website-demo."
  type        = string
  nullable    = false
  validation {
    condition     = length(regexall("^[a-zA-Z][\\w-]{3,63}$", var.rds_name)) > 0
    error_message = "Invalid input. Please re-enter."
  }
}

variable "rds_flavor" {
  default     = "rds.mysql.n1.large.2.ha"
  description = "RDS instance flavor. For more flavors, see https://support.huaweicloud.com/productdesc-rds/rds_01_0034.html. Default value: rds.mysql.n1.large.2.ha (The primary and standby general-purpose RDS instances need to use 2 vCPUs and 4 GB memory.)"
  type        = string
  nullable    = false
  validation {
    condition     = length(regexall("^(rds.mysql.)(n1.|x1.|p1.)(x|2x|4x|8x|16x|)large.(2|4|8)(.ha||.rr)$", var.rds_flavor)) > 0
    error_message = "Invalid input. Please re-enter."
  }
}

variable "rds_volume_size" {
  default     = 100
  description = "RDS instance disk size. The default storage type is cloud SSD, and the unit is GB. The value must be an integer multiple of 10. The default value is 100. Value range: 40-4,000。"
  type        = "number"
  nullable    = false
  validation {
    condition     = length(regexall("^([4-9]|[1-9]\\d|[1-3]\\d{2}|400)0$", var.rds_volume_size)) > 0
    error_message = "Invalid input. Please re-enter."
  }
}

variable "rds_password" {
  default     = ""
  description = "Password of an RDS instance. The default administrator account is root. The password can contain 8 to 32 characters, which must include at least three types of the following characters: uppercase letters, lowercase letters, digits, or the following special characters: (~!@#%^-_=)"
  type        = string
  nullable    = false
  sensitive   = true
}

variable "redis_name" {
  default     = "magento-ecommerce-website-demo"
  description = "Name of a DCS for Redis instance. The value can contain 4 to 64 characters, including only letters, digits, hyphens (-), and underscores (_). It must start with a letter or digit. The default value is magento-ecommerce-website-demo."
  type        = string
  nullable    = false
}

variable "redis_capacity" {
  default     = 2
  description = "Total memory of primary/standby DCS Redis instances. The unit is GB. For details, see https://support.huaweicloud.com/productdesc-dcs/dcs-pd-0522002.html. The default value is 2."
  type        = "number"
  nullable    = false
  validation {
    condition     = contains([0.125, 0.25, 0.5, 1, 2, 4, 8, 16, 24, 32, 48, 64], var.redis_capacity)
    error_message = "Invalid input, please re-enter."
  }
}

variable "redis_password" {
  default     = ""
  description = "Initial password of a DCS for Redis instance. The value can contain 8 to 64 characters, including at least three types of the following characters: uppercase letters, lowercase letters, digits, and special characters: (~!@#%^-_=)"
  type        = string
  nullable    = false
  sensitive   = true
}

variable "css_name" {
  default     = "magento-ecommerce-website-demo"
  description = "Name of a CSS Elasticsearch cluster. The value can contain 4 to 32 characters, including only letters, digits, hyphens (-), and underscores (_). It must start with a letter. The default value is magento-ecommerce-website-demo."
  type        = string
  nullable    = false
  validation {
    condition     = length(regexall("^[a-zA-Z][\\w-]{3,31}$", var.css_name)) > 0
    error_message = "Invalid input. Please re-enter."
  }
}

variable "elasticsearch_flavor" {
  default     = "ess.spec-4u8g"
  description = "Elasticsearch cluster node specification. The specification can be Compute-intensive: ess.spec-4u8g, ess.spec-8u16g, ess.spec-16u32g, and ess.spec-32u64g; General computing: ess.spec-4u16g, ess.spec-8u32g, ess.spec-16u64g, and ess.spec-32u128g; Memory-optimized: ess.spec-4u32g, ess.spec-8u64g, ess.spec-16u128g, and ess.spec-32u256g. The default value is ess.spec-4u8g."
  type        = string
  nullable    = false
  validation {
    condition     = contains(["ess.spec-4u8g", "ess.spec-8u16g", "ess.spec-16u32g", "ess.spec-32u64g", "ess.spec-4u16g", "ess.spec-8u32g", "ess.spec-16u64g", "ess.spec-32u128g", "ess.spec-4u32g", "ess.spec-8u64g", "ess.spec-16u128g", "ess.spec-32u256g"], var.elasticsearch_flavor)
    error_message = "Invalid input, please re-enter."
  }
}

variable "elasticsearch_node_number" {
  default     = 3
  description = "Number of Elasticsearch cluster nodes. Three or more nodes are recommended for high availability. The default value is 3. Value range: 1-32。"
  type        = "number"
  nullable    = false
  validation {
    condition     = length(regexall("^([1-9]|[1-2]\\d|3[0-2])$", var.elasticsearch_node_number)) > 0
    error_message = "Invalid input. Please re-enter."
  }
}

variable "elasticsearch_volume_size" {
  default     = 100
  description = "Disk size of Elasticsearch cluster nodes. The default node storage type is Ultra-high I/O. The value varies depending on the specifications. The default value is 100. Value range: 40-20,480。"
  type        = "number"
  nullable    = false
  validation {
    condition     = length(regexall("^([4-9]\\d|[1-9]\\d{2,3}|1\\d{4}|20[0-3]\\d{2}|204[0-7]\\d|20480)$", var.elasticsearch_volume_size)) > 0
    error_message = "Invalid input. Please re-enter."
  }
}

variable "elasticsearch_password" {
  default     = ""
  description = "Initial password of the Elasticsearch cluster admin in the specific security mode. Do not use the administrator name, or the administrator name spelled backwards. The value can contain 8 to 32 characters, including at least three types of the following characters: uppercase letters, lowercase letters, digits, and special characters: (~!@#%^-_=)"
  type        = string
  nullable    = false
  sensitive   = true
}

variable "cbr_vault_name" {
  default     = "magento-ecommerce-website-demo"
  description = "Name of the CBR server backup vault. It is used to create a full-ECS image for Magento server backups. The default image name is {ecs_name}-ims. The value can contain 1 to 64 characters, including only letters, digits, underscores (_), and hyphens. The default value is magento-ecommerce-website-demo."
  type        = string
  nullable    = "false"
}

variable "sfs_turbo_name" {
  default     = "magento-ecommerce-website-demo"
  description = "SFS Turbo name. The value can contain 4 to 64 characters, including only letters, digits, underscores (_), and hyphens (-). It must start with a letter. The default value is magento-ecommerce-website-demo."
  type        = string
  nullable    = false
  validation {
    condition     = length(regexall("^[a-zA-Z][\\w-]{3,63}$", var.sfs_turbo_name)) > 0
    error_message = "Invalid input. Please re-enter."
  }
}

variable "sfs_turbo_size" {
  default     = 500
  description = "SFS Turbo capacity, in GB. The default file system type is Standard. The default value is 500GB. Value range: 500-32,768。"
  type        = "number"
  nullable    = false
  validation {
    condition     = length(regexall("^([5-9]\\d{2}|[1-9]\\d{3}|[1-2]\\d{4}|3[0-1]\\d{3}|32[0-6]\\d{2}|327[0-5]\\d|3276[0-8])$", var.sfs_turbo_size)) > 0
    error_message = "Invalid input, please re-enter."
  }
}

variable "ecs_name" {
  default     = "magento-ecommerce-website-demo"
  description = "Elastic Cloud Server (ECS) name, which must be unique. The naming format is {ecs_name}-X. X can be from 1 to 16. The value can contain 1 to 52 characters, including only letters, digits, underscores (_), hyphens (-), and periods (.). The default value is magento-ecommerce-website-demo."
  type        = string
  nullable    = "false"
}

variable "ecs_number" {
  default     = 2
  description = "ECS quantity. The default value is 2. Value range: 2-16。"
  type        = "number"
  nullable    = false
  validation {
    condition     = length(regexall("^([2-9]|1[0-6])$", var.ecs_number)) > 0
    error_message = "Invalid input, please re-enter."
  }
}

variable "ecs_flavor" {
  default     = "s6.xlarge.2"
  description = "ECS flavor. You are advised to use an ECS with 4 vCPUs and 8 GB memory or higher specifications. For more flavors, refer to the deployment guide. The default value is s6.xlarge.2 (s6 | 4 vCPUs | 8 GB)."
  type        = string
  nullable    = false
  validation {
    condition     = length(regexall("^([a-z][a-z0-9]{0,3}\\.)(x||[1-9][0-9]{0,1}x)large\\.[1-9][0-9]{0,1}$", var.ecs_flavor)) > 0
    error_message = "Invalid input. Please re-enter."
  }
}

variable "ecs_password" {
  default     = ""
  description = "ECS password. The default administrator account is root. The value can contain 8 to 26 characters, including at least three types of the following characters: uppercase letters, lowercase letters, digits, and special characters: (~!@#%^-_=)"
  type        = string
  nullable    = false
  sensitive   = true
}

variable "system_disk_size" {
  default     = 100
  description = "The system disk size of the ECS. The default disk type is General Purpose SSD, and the unit is GB. The system disk can only be increased. The default value is 100. Value range: 40-1,024。"
  type        = "number"
  nullable    = false
  validation {
    condition     = length(regexall("^([4-9]\\d|[1-9]\\d{2}|10[0-1][0-9]|102[0-4])$", var.system_disk_size)) > 0
    error_message = "Invalid input, please re-enter."
  }
}

variable "elb_name" {
  default     = "magento-ecommerce-website-demo"
  description = "Load balancer name. The value can contain 1 to 64 characters, including only letters, digits, underscores (_), hyphens (-), and periods (.). The default value is magento-ecommerce-website-demo."
  type        = string
  nullable    = "false"
}

variable "magento_admin_firstname" {
  default     = "magento"
  description = "Username of the Magento administrator. The value can contain 1 to 40 characters, including letters, digits, underscores (_), hyphens (-), and hyphens, and periods (.). The default value is magento."
  type        = string
  nullable    = "false"
  validation {
    condition     = length(regexall("^[\\w-\\.]{1,40}$", var.magento_admin_firstname)) > 0
    error_message = "Invalid input, please re-enter."
  }
}

variable "magento_admin_lastname" {
  default     = "magento"
  description = "Last name of the Magento administrator. The value can contain 1 to 40 characters, including letters, digits, underscores (_), hyphens (-), and periods (.). The default value is magento."
  type        = string
  nullable    = "false"
  validation {
    condition     = length(regexall("^[\\w-\\.]{1,40}$", var.magento_admin_lastname)) > 0
    error_message = "Invalid input, please re-enter."
  }
}

variable "magento_admin_password" {
  default     = ""
  description = "Password of the Magento administrator. The default username or logging in to the Magento website is admin. The password must contain at least seven characters, including at least three types of the following characters: uppercase letters, lowercase letters, digits, and special characters: (~!@#%^-_=), and it cannot contain any username or the username spelled backwards."
  type        = string
  nullable    = false
  sensitive   = true
}

variable "magento_admin_email" {
  default     = ""
  description = "Email address used by the Magento administrator, which can be a personal or an enterprise email address."
  type        = string
  nullable    = false
  validation {
    condition     = length(regexall("^\\w+([-+.]\\w+)*@\\w+([-.]\\w+)*\\.\\w+([-.]\\w+)*$", var.magento_admin_email)) > 0
    error_message = "Invalid input, please re-enter."
  }
}

variable "magento_public_key" {
  default     = ""
  description = "Public authentication keys generated by your Commerce Marketplace account. For details, refer to https://experienceleague.adobe.com/en/docs/commerce-operations/installation-guide/prerequisites/authentication-keys."
  type        = string
  nullable    = false
  sensitive   = true
  validation {
    condition     = length(regexall("^[a-z0-9]{32}$", var.magento_public_key)) > 0
    error_message = "Invalid input, please re-enter."
  }
}

variable "magento_private_key" {
  default     = ""
  description = "Private authentication keys generated by your Commerce Marketplace account."
  type        = string
  nullable    = false
  sensitive   = true
  validation {
    condition     = length(regexall("^[a-z0-9]{32}$", var.magento_private_key)) > 0
    error_message = "Invalid input, please re-enter."
  }
}

variable "charging_mode" {
  default     = "postPaid"
  description = "Billing mode. By default, expenses are automatically deducted. The value can be postPaid (pay-per-use) or prePaid (yearly/monthly). The default value is postPaid."
  type        = string
  nullable    = false
  validation {
    condition     = contains(["postPaid", "prePaid"], var.charging_mode)
    error_message = "Invalid input, please re-enter."
  }
}

variable "charging_unit" {
  default     = "month"
  description = "Subscription period type. This parameter is valid only when the charging_mode is set to prePaid (yearly/monthly). The value can be month or year. The default value is month."
  type        = string
  nullable    = false
  validation {
    condition     = contains(["month", "year"], var.charging_unit)
    error_message = "Invalid input, please re-enter."
  }
}

variable "charging_period" {
  default     = 1
  description = "Subscription period. This parameter is valid only when charging_mode is set to prePaid (yearly/monthly). The default value is 1. Value range: 1-9 (charging_unit set to month); 1-3 (charging_unit set to year)"
  type        = "number"
  nullable    = false
  validation {
    condition     = length(regexall("^[1-9]$", var.charging_period)) > 0
    error_message = "Invalid input, please re-enter."
  }
}

data "huaweicloud_availability_zones" "az" {
}

data "huaweicloud_images_image" "centos" {
  name        = "CentOS 7.6 64bit"
  visibility  = "public"
  most_recent = true
}

data "huaweicloud_dcs_flavors" "dcs_flavors" {
  engine_version   = "6.0"
  cache_mode       = "ha"
  capacity         = var.redis_capacity
  cpu_architecture = "x86_64"
}

data "huaweicloud_rds_instances" "rds_instance" {
  depends_on     = ["huaweicloud_rds_instance.rds_instance_single", "huaweicloud_rds_instance.rds_instance_ha"]
  name           = var.rds_name
  datastore_type = "MySQL"
  vpc_id         = huaweicloud_vpc_subnet.subnet.vpc_id
  subnet_id      = huaweicloud_vpc_subnet.subnet.id
}

resource "huaweicloud_vpc" "vpc" {
  enterprise_project_id = var.enterprise_project_id
  name                  = var.vpc_name
  cidr                  = "192.168.0.0/16"
}

resource "huaweicloud_vpc_subnet" "subnet" {
  name       = var.vpc_name
  cidr       = "192.168.1.0/24"
  gateway_ip = "192.168.1.1"
  vpc_id     = huaweicloud_vpc.vpc.id
}

resource "huaweicloud_networking_secgroup" "secgroup" {
  name                  = var.security_group_name
  enterprise_project_id = var.enterprise_project_id
}

resource "huaweicloud_networking_secgroup_rule" "allow_ping" {
  description       = "Allows ping operations to test ECS connectivity."
  direction         = "ingress"
  ethertype         = "IPv4"
  protocol          = "icmp"
  remote_ip_prefix  = "0.0.0.0/0"
  security_group_id = huaweicloud_networking_secgroup.secgroup.id
}

resource "huaweicloud_networking_secgroup_rule" "allow_frontend" {
  description       = "Allows to access the Magento website over port 80."
  direction         = "ingress"
  ethertype         = "IPv4"
  ports             = 80
  protocol          = "tcp"
  remote_ip_prefix  = "0.0.0.0/0"
  security_group_id = huaweicloud_networking_secgroup.secgroup.id
}

resource "huaweicloud_networking_secgroup_rule" "allow_elb_accessing_ecs" {
  security_group_id = huaweicloud_networking_secgroup.secgroup.id
  description       = "Allows ELB to access the Magento servers."
  direction         = "ingress"
  ethertype         = "IPv4"
  remote_ip_prefix  = "100.125.0.0/16"
}

resource "huaweicloud_vpc_eip" "eip_ecs" {
  enterprise_project_id = var.enterprise_project_id
  count                 = var.ecs_number
  name                  = "${var.vpc_name}-ecs"
  bandwidth {
    name        = "${var.vpc_name}-ecs"
    share_type  = "PER"
    size        = "300"
    charge_mode = "traffic"
  }
  publicip {
    type = "5_bgp"
  }
  charging_mode = "postPaid"
}

resource "huaweicloud_vpc_eip" "eip_elb" {
  enterprise_project_id = var.enterprise_project_id
  name                  = "${var.vpc_name}-elb"
  bandwidth {
    name        = "${var.vpc_name}-elb"
    share_type  = "PER"
    size        = var.eip_bandwidth_size
    charge_mode = "bandwidth"
  }
  publicip {
    type = "5_bgp"
  }
  charging_mode = var.charging_mode
  period_unit   = var.charging_unit
  period        = var.charging_period
}

resource "huaweicloud_compute_servergroup" "servergroup" {
  name     = "${var.ecs_name}-servergroup"
  policies = ["anti-affinity"]
}

resource "huaweicloud_rds_instance" "rds_instance_ha" {
  enterprise_project_id = var.enterprise_project_id
  count                 = length(regexall("^*.ha$", var.rds_flavor)) > 0 ? 1 : 0
  name                  = var.rds_name
  flavor                = var.rds_flavor
  ha_replication_mode   = "async"
  vpc_id                = huaweicloud_vpc_subnet.subnet.vpc_id
  subnet_id             = huaweicloud_vpc_subnet.subnet.id
  security_group_id     = huaweicloud_networking_secgroup.secgroup.id
  availability_zone     = ["${data.huaweicloud_availability_zones.az.names[0]}", "${data.huaweicloud_availability_zones.az.names[1]}"]
  db {
    password = var.rds_password
    type     = "MySQL"
    version  = "8.0"
  }
  volume {
    type = "CLOUDSSD"
    size = var.rds_volume_size
  }
  backup_strategy {
    keep_days  = 7
    start_time = "02:00-03:00"
  }
  charging_mode = var.charging_mode
  period_unit   = var.charging_unit
  period        = var.charging_period
}

resource "huaweicloud_rds_instance" "rds_instance_single" {
  enterprise_project_id = var.enterprise_project_id
  count                 = length(regexall("^*.ha$", var.rds_flavor)) > 0 ? 0 : 1
  name                  = var.rds_name
  flavor                = var.rds_flavor
  vpc_id                = huaweicloud_vpc_subnet.subnet.vpc_id
  subnet_id             = huaweicloud_vpc_subnet.subnet.id
  security_group_id     = huaweicloud_networking_secgroup.secgroup.id
  availability_zone     = ["${data.huaweicloud_availability_zones.az.names[0]}"]
  db {
    password = var.rds_password
    type     = "MySQL"
    version  = "8.0"
  }
  volume {
    type = "CLOUDSSD"
    size = var.rds_volume_size
  }
  backup_strategy {
    keep_days  = 7
    start_time = "02:00-03:00"
  }
  charging_mode = var.charging_mode
  period_unit   = var.charging_unit
  period        = var.charging_period
}

resource "huaweicloud_rds_database" "database" {
  instance_id   = data.huaweicloud_rds_instances.rds_instance.instances[0].id
  name          = "magento"
  character_set = "utf8mb4"
}

resource "huaweicloud_dcs_instance" "redis_instance" {
  enterprise_project_id = var.enterprise_project_id
  name                  = var.redis_name
  engine                = "Redis"
  engine_version        = "6.0"
  capacity              = var.redis_capacity
  flavor                = data.huaweicloud_dcs_flavors.dcs_flavors.flavors[0].name
  availability_zones    = ["${data.huaweicloud_availability_zones.az.names[0]}", "${data.huaweicloud_availability_zones.az.names[1]}"]
  password              = var.redis_password
  vpc_id                = huaweicloud_vpc.vpc.id
  subnet_id             = huaweicloud_vpc_subnet.subnet.id
  whitelist_enable      = false
  backup_policy {
    backup_type = "auto"
    save_days   = 3
    backup_at   = [1, 3, 5, 7]
    begin_at    = "02:00-04:00"
  }
  charging_mode = var.charging_mode
  period_unit   = var.charging_unit
  period        = var.charging_period
}

resource "huaweicloud_css_cluster" "elasticsearch_cluster_postPaid" {
  count                 = var.charging_mode == "postPaid" ? 1 : 0
  enterprise_project_id = var.enterprise_project_id
  name                  = var.css_name
  engine_type           = "elasticsearch"
  engine_version        = "7.10.2"
  security_mode         = true
  password              = var.elasticsearch_password
  vpc_id                = huaweicloud_vpc.vpc.id
  subnet_id             = huaweicloud_vpc_subnet.subnet.id
  security_group_id     = huaweicloud_networking_secgroup.secgroup.id
  availability_zone     = local.css_az
  vpcep_endpoint {
    endpoint_with_dns_name = false
    whitelist              = ["*"]
  }
  backup_strategy {
    keep_days  = 7
    start_time = "00:00 GMT+08:00"
  }
  ess_node_config {
    flavor          = var.elasticsearch_flavor
    instance_number = var.elasticsearch_node_number
    volume {
      volume_type = "ULTRAHIGH"
      size        = var.elasticsearch_volume_size
    }
  }
}

resource "huaweicloud_css_cluster" "elasticsearch_cluster_prePaid" {
  count                 = var.charging_mode == "postPaid" ? 0 : 1
  enterprise_project_id = var.enterprise_project_id
  name                  = var.css_name
  engine_type           = "elasticsearch"
  engine_version        = "7.10.2"
  security_mode         = true
  password              = var.elasticsearch_password
  vpc_id                = huaweicloud_vpc.vpc.id
  subnet_id             = huaweicloud_vpc_subnet.subnet.id
  security_group_id     = huaweicloud_networking_secgroup.secgroup.id
  availability_zone     = local.css_az
  vpcep_endpoint {
    endpoint_with_dns_name = false
    whitelist              = ["*"]
  }
  backup_strategy {
    keep_days  = 7
    start_time = "00:00 GMT+08:00"
  }
  ess_node_config {
    flavor          = var.elasticsearch_flavor
    instance_number = var.elasticsearch_node_number
    volume {
      volume_type = "ULTRAHIGH"
      size        = var.elasticsearch_volume_size
    }
  }
  charging_mode = "prePaid"
  period_unit   = var.charging_unit
  period        = var.charging_period
}

resource "huaweicloud_identity_agency" "identity_agency" {
  delegated_service_name = "op_svc_ecs"
  name                   = var.ecs_name
  duration               = "ONEDAY"
  project_role           = ["{'project': 'ap-southeast-3', 'roles': ['ECS FullAccess', 'IMS FullAccess', 'CSS FullAccess', 'VPC Administrator', 'VPCEndpoint Administrator', 'VPC Administrator', 'Server Administrator', 'DNS Administrator']}"]
}

resource "huaweicloud_cbr_vault" "cbr_vault" {
  enterprise_project_id = var.enterprise_project_id
  name                  = var.cbr_vault_name
  type                  = "server"
  protection_type       = "backup"
  size                  = 100
  charging_mode         = var.charging_mode
  period_unit           = var.charging_unit
  period                = var.charging_period
}

resource "huaweicloud_sfs_turbo" "sfs_turbo" {
  enterprise_project_id = var.enterprise_project_id
  name                  = var.sfs_turbo_name
  size                  = var.sfs_turbo_size
  share_type            = "STANDARD"
  enhanced              = false
  vpc_id                = huaweicloud_vpc_subnet.subnet.vpc_id
  subnet_id             = huaweicloud_vpc_subnet.subnet.id
  security_group_id     = huaweicloud_networking_secgroup.secgroup.id
  availability_zone     = data.huaweicloud_availability_zones.az.names[0]
  charging_mode         = var.charging_mode
  period_unit           = var.charging_unit
  period                = var.charging_period
}

resource "huaweicloud_compute_instance" "magento1" {
  depends_on                  = ["huaweicloud_css_cluster.elasticsearch_cluster_postPaid", "huaweicloud_css_cluster.elasticsearch_cluster_prePaid"]
  enterprise_project_id       = var.enterprise_project_id
  name                        = "${var.ecs_name}-1"
  availability_zone           = data.huaweicloud_availability_zones.az.names[1]
  image_id                    = data.huaweicloud_images_image.centos.id
  flavor_id                   = var.ecs_flavor
  security_group_ids          = ["${huaweicloud_networking_secgroup.secgroup.id}"]
  system_disk_type            = "GPSSD"
  system_disk_size            = var.system_disk_size
  admin_pass                  = var.ecs_password
  delete_disks_on_termination = true
  network {
    uuid = huaweicloud_vpc_subnet.subnet.id
  }
  scheduler_hints {
    group = huaweicloud_compute_servergroup.servergroup.id
  }
  agency_name   = huaweicloud_identity_agency.identity_agency.name
  agent_list    = "hss,ces"
  eip_id        = huaweicloud_vpc_eip.eip_ecs[0].id
  charging_mode = var.charging_mode
  period_unit   = var.charging_unit
  period        = var.charging_period
  user_data     = <<-EOT
#!/bin/bash
echo 'root:${var.ecs_password}' | chpasswd
wget -P /tmp/ {{install-magento.sh}}
chmod +x /tmp/install_magento.sh
source /tmp/install_magento.sh ${huaweicloud_vpc_eip.eip_elb.address} ${data.huaweicloud_rds_instances.rds_instance.instances[0].fixed_ip} ${var.rds_password} ${huaweicloud_dcs_instance.redis_instance.private_ip} ${var.redis_password} ${var.elasticsearch_password} ${huaweicloud_sfs_turbo.sfs_turbo.export_location} ${var.magento_admin_firstname} ${var.magento_admin_lastname} ${var.magento_admin_password} ${var.magento_admin_email} ${var.magento_public_key} ${var.magento_private_key} ${var.ecs_name}-ims ${huaweicloud_cbr_vault.cbr_vault.id} ${var.enterprise_project_id} > /tmp/install_magento.log 2>&1
rm -rf /tmp/install_magento.sh
  EOT
}

resource "huaweicloud_compute_instance" "magento2" {
  depends_on                  = ["huaweicloud_compute_instance.magento1"]
  enterprise_project_id       = var.enterprise_project_id
  count                       = var.ecs_number - 1
  name                        = "${var.ecs_name}-${count.index + 2}"
  availability_zone           = local.ecs_az[count.index % length(local.ecs_az)]
  image_id                    = data.huaweicloud_images_image.centos.id
  flavor_id                   = var.ecs_flavor
  security_group_ids          = ["${huaweicloud_networking_secgroup.secgroup.id}"]
  system_disk_type            = "GPSSD"
  system_disk_size            = var.system_disk_size
  admin_pass                  = var.ecs_password
  delete_disks_on_termination = true
  network {
    uuid = huaweicloud_vpc_subnet.subnet.id
  }
  scheduler_hints {
    group = huaweicloud_compute_servergroup.servergroup.id
  }
  agency_name   = huaweicloud_identity_agency.identity_agency.name
  agent_list    = "hss,ces"
  eip_id        = huaweicloud_vpc_eip.eip_ecs[count.index + 1].id
  charging_mode = var.charging_mode
  period_unit   = var.charging_unit
  period        = var.charging_period
  user_data     = <<-EOT
#!/bin/bash
echo 'root:${var.ecs_password}' | chpasswd
wget -P /tmp/ {{install-magento.sh}}
chmod +x /tmp/modify_specification.sh
sh /tmp/modify_specification.sh ${var.ecs_name}-ims ${var.ecs_password} > /tmp/modify_specification.log 2>&1
rm -rf /tmp/modify_specification.sh
  EOT
}

resource "huaweicloud_lb_loadbalancer" "elb" {
  enterprise_project_id = var.enterprise_project_id
  name                  = var.elb_name
  vip_subnet_id         = huaweicloud_vpc_subnet.subnet.subnet_id
}

resource "huaweicloud_lb_listener" "elb_listener" {
  loadbalancer_id = huaweicloud_lb_loadbalancer.elb.id
  protocol        = "TCP"
  protocol_port   = "80"
}

resource "huaweicloud_lb_pool" "elb_pool" {
  lb_method   = "ROUND_ROBIN"
  listener_id = huaweicloud_lb_listener.elb_listener.id
  name        = var.elb_name
  protocol    = "TCP"
}

resource "huaweicloud_lb_member" "elb_member1" {
  address       = huaweicloud_compute_instance.magento1.access_ip_v4
  pool_id       = huaweicloud_lb_pool.elb_pool.id
  protocol_port = 80
  subnet_id     = huaweicloud_vpc_subnet.subnet.subnet_id
  weight        = 1
}

resource "huaweicloud_lb_member" "elb_member2" {
  count         = var.ecs_number - 1
  address       = huaweicloud_compute_instance.magento2[count.index].access_ip_v4
  pool_id       = huaweicloud_lb_pool.elb_pool.id
  protocol_port = 80
  subnet_id     = huaweicloud_vpc_subnet.subnet.subnet_id
  weight        = 1
}

resource "huaweicloud_lb_monitor" "elb_monitor" {
  delay       = 5
  max_retries = 3
  pool_id     = huaweicloud_lb_pool.elb_pool.id
  timeout     = 3
  type        = "TCP"
}

resource "huaweicloud_vpc_eip_associate" "eip_associate_appgateway" {
  port_id   = huaweicloud_lb_loadbalancer.elb.vip_port_id
  public_ip = huaweicloud_vpc_eip.eip_elb.address
}

output "输出" {
  value = "After the deployment is complete, the script are executed. The deployment takes about 30 minutes, which will be delayed by network fluctuations. You can log in to the ECS to view the script execution progress in /tmp/install_magento.log. Locate the Magento servers created for this solution, and check whether the images of all servers except magento-ecommerce-website-demo-1 are var.magento-ecommerce-website-demo-ims. If yes, all server environments are successfully deployed. You can visit the e-commerce website at http://${huaweicloud_vpc_eip.eip_elb.address}"
}

