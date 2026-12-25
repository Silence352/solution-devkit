terraform {
  required_providers {
    huaweicloud = {
      source  = "huawei.com/provider/huaweicloud"
      version = ">=1.40.1"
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

variable "topic_name" {
  default     = "serverless_alert_notifier_smn_demo"
  description = "消息通知服务SMN主题的名字，不支持重名。Topic名称只能包含大写字母、小写字母、数字、-和_，且必须由大写字母、小写字母或数字开头，长度为1到255个字符。默认为serverless_alert_notifier_smn_demo。"
  type        = string
}

variable "secret_name" {
  default     = ""
  description = "存储在数据加密服务DEW中的企业微信凭证名称，企业微信凭证获取以及存储请参照部署指南。"
  type        = string
  sensitive   = true
}

variable "condition_cpu_value" {
  default     = 70
  description = "指定CPU使用率平均值大于百分之多少时发送告警推送。取值范围：0-100。默认70。"
  type        = "number"
}

variable "condition_disk_value" {
  default     = 70
  description = "指定系统盘使用率平均值大于百分之多少时发送告警推送。取值范围：0-100。默认70。"
  type        = "number"
}

variable "condition_mem_value" {
  default     = 70
  description = "指定内存使用率平均值大于百分之多少时发送告警推送。取值范围：0-100。默认70。"
  type        = "number"
}

data "huaweicloud_compute_instances" "compute_instances" {
  status = "ACTIVE"
}

data "huaweicloud_csms_secret_version" "secret" {
  secret_name = var.secret_name
}

resource "huaweicloud_ces_alarmrule" "alarmrule_cpu" {
  alarm_actions = ["{'notification_list': ['${huaweicloud_smn_topic.smn_topic.id}'], 'type': 'notification'}"]
  alarm_name    = "${var.topic_name}-ces-cpu"
  condition     = ["{'comparison_operator': '>', 'count': 1, 'filter': 'average', 'period': 1, 'unit': '%', 'value': '${var.condition_cpu_value}'}"]
  count         = length(local.ecs_ids)
  metric        = ["{'dimensions': [{'name': 'instance_id', 'value': '${local.ecs_ids[count.index]}'}], 'metric_name': 'cpu_util', 'namespace': 'SYS.ECS'}"]
}

resource "huaweicloud_ces_alarmrule" "alarmrule_disk" {
  alarm_actions = ["{'notification_list': ['${huaweicloud_smn_topic.smn_topic.id}'], 'type': 'notification'}"]
  alarm_name    = "${var.topic_name}-ces-disk"
  condition     = ["{'comparison_operator': '>', 'count': 1, 'filter': 'average', 'period': 1, 'unit': '%', 'value': '${var.condition_disk_value}'}"]
  count         = length(local.ecs_ids)
  metric        = ["{'dimensions': [{'name': 'instance_id', 'value': '${local.ecs_ids[count.index]}'}], 'metric_name': 'disk_util_inband', 'namespace': 'SYS.ECS'}"]
}

resource "huaweicloud_ces_alarmrule" "alarmrule_mem" {
  alarm_actions = ["{'notification_list': ['${huaweicloud_smn_topic.smn_topic.id}'], 'type': 'notification'}"]
  alarm_name    = "${var.topic_name}-ces-mem"
  condition     = ["{'comparison_operator': '>', 'count': 1, 'filter': 'average', 'period': 1, 'unit': '%', 'value': '${var.condition_mem_value}'}"]
  count         = length(local.ecs_ids)
  metric        = ["{'dimensions': [{'name': 'instance_id', 'value': '${local.ecs_ids[count.index]}'}], 'metric_name': 'mem_util', 'namespace': 'SYS.ECS'}"]
}

resource "huaweicloud_fgs_function" "function" {
  app         = "default"
  code_type   = "inline"
  func_code   = <<-EOT
# -*- coding:utf-8 -*-
import json
import requests
s = requests.session()
secretName = ${data.huaweicloud_csms_secret_version.secret.secret_text}
corpId = secretName['corpId']
corpSecret = secretName['corpSecret']
agentid = secretName['agentId']
def get_token(corpId, corpSecret):
    url = "https://qyapi.weixin.qq.com/cgi-bin/gettoken?corpid={0}&corpsecret={1}".format(corpId, corpSecret)
    rep = s.get(url)
    if rep.status_code == 200:
        content = json.loads(rep.content)
            # Check errcode to verify the call is succeed
        if content['errcode'] == 0:# If succeed
            return content['access_token']
        else:                # If failed
            raise Exception('Non-zero errorcode: {}'.format(content['errcode']))
    else:
        raise Exception('Request failed with return code: {}'.format(rep.status_code))

def send_text_msg(msg):
    token = get_token(corpId, corpSecret)
    url = "https://qyapi.weixin.qq.com/cgi-bin/message/send?access_token=" + token
    header = {
        "Content-Type": "application/json"
    }
    
    form_data = {
        "touser": "@all",
        "toparty": "",
        "totag": "",
        "msgtype": "text",
        "agentid": agentid,
        "text" : {
            "content": "%s" %(msg)
        }
    }

    rep = s.post(url, data=json.dumps(form_data).encode('utf-8'), headers=header, verify=False)
    if rep.status_code == 200:
        content = json.loads(rep.content)
        if content['errcode'] == 0:
            # If succeed
            pass
        else:
            raise Exception('Errcode: {} , Errmsg: {}'.format(content['errcode'], content['errmsg']))
    else:
        raise Exception('Request failed with status_code: {}'.format(rep.status_code))

def handler (event, context):
    message = event['record'][0]['smn']['message'] #json.dumps(event)
    send_text_msg(message)
    return {
        "statusCode": 200,
        "isBase64Encoded": False,
        "body": json.dumps(event),
        "headers": {
            "Content-Type": "application/json"
        }
    }

  EOT
  handler     = "index.handler"
  memory_size = 128
  name        = "${var.topic_name}-function"
  runtime     = "Python3.6"
  timeout     = 3
}

resource "huaweicloud_fgs_trigger" "fgs_trigger" {
  function_urn = huaweicloud_fgs_function.function.urn
  smn          = ["{'topic_urn': '${huaweicloud_smn_topic.smn_topic.topic_urn}'}"]
  status       = "ACTIVE"
  type         = "SMN"
}

resource "huaweicloud_smn_topic" "smn_topic" {
  name = var.topic_name
}

