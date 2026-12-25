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
    iam = "iam.ap-southeast-1.myhuaweicloud.com"
    dns = "dns.ap-southeast-1.myhuaweicloud.com"
    bss = "bss.myhuaweicloud.com"
  }
  insecure = true
  region   = "ap-southeast-1"
  auth_url = "https://iam.ap-southeast-1.myhuaweicloud.com/v3"
}

variable "bucket_name" {
  default     = ""
  description = "OBS桶名称，用于存放应用数据，全局唯一。取值范围：仅支持小写字母、数字、中划线（-）、英文句号（.）， 长度 3~63个字符。"
  type        = string
  nullable    = false
  validation {
    condition     = length(regexall("^[a-z\\d\\.-]{3,63}$", var.bucket_name)) > 0
    error_message = "Invalid input. Please re-enter."
  }
}

variable "accelerate_domain" {
  default     = ""
  description = "加速域名，输入需加速的应用访问域名地址，该域名必须为在工信部已经备案域名，此域名建议为publicZone_domain公网域名的二级域名。取值范围：域名用字母（A-Z，a-z，大小写等价）、数字（0-9）和连接符（-）组成，各级域名之间用实点（.）连接，国际域名75个字符。注意连接符（-）不能作为域名的开头或结尾字符。示例：download.game-apk1.com。"
  type        = string
  nullable    = false
}

variable "publicZone_domain" {
  default     = ""
  description = "公网域名地址，用户业务系统对外提供服务的域名。取值范围：域名用字母（A-Z，a-z，大小写等价）、数字（0-9）和连接符（-）组成，各级域名之间用实点（.）连接，国际域名75个字符。注意连接符（-）不能作为域名的开头或结尾字符。示例：game-apk1.com。"
  type        = string
  nullable    = false
}

variable "service_type" {
  default     = "download"
  description = "加速业务类型，默认“download”，可根据业务实际需求选择。取值范围：“download”：表示业务类型为文件下载加速；“web”：则表示类型为网站加速 ；“video”：则表示业务类型为点播加速 。"
  type        = string
  nullable    = false
  validation {
    condition     = contains(["download", "web", "video"], var.service_type)
    error_message = "Invalid input. Please re-enter."
  }
}

resource "huaweicloud_obs_bucket" "bucket" {
  acl      = "public-read"
  bucket   = var.bucket_name
  multi_az = true
}

resource "huaweicloud_obs_bucket_policy" "policy" {
  bucket = huaweicloud_obs_bucket.bucket.id
  policy = <<-EOT
  {
        "Statement": [{
                "Action": ["GetObject"],
                "Effect": "Allow",
                "Principal": {
                        "ID": "*"
                },
                "Resource": "${var.bucket_name}/*",
                "Sid": "AddPerm"
        }]
  }

  EOT
}

resource "huaweicloud_cdn_domain" "domain" {
  name    = var.accelerate_domain
  sources = ["{'active': 1, 'origin': '${huaweicloud_obs_bucket.bucket.bucket_domain_name}', 'origin_type': 'obs_bucket'}"]
  type    = var.service_type
}

resource "huaweicloud_dns_recordset" "recordse" {
  description = "record set。"
  name        = var.accelerate_domain
  records     = ["${huaweicloud_cdn_domain.domain.cname}"]
  ttl         = 3000
  type        = "CNAME"
  zone_id     = huaweicloud_dns_zone.zone.id
}

resource "huaweicloud_dns_zone" "zone" {
  name      = var.publicZone_domain
  ttl       = 3000
  zone_type = "public"
}

