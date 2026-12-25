# DeepSeek-R1 蒸馏模型单机部署(cn-north-4)

## 目标
- Ubuntu 22.04 ECS,部署 Ollama 推理服务,加载 DeepSeek-R1-Distill-Qwen-1.5B
- 模型权重预打包: https://documentation-samples.obs.cn-north-4.myhuaweicloud.com/solution-as-code-publicbucket/<方案>/weights/deepseek-r1-1.5b.tar.gz
- Ollama 二进制 OBS 托管: .../binaries/ollama-linux-amd64.tgz
- API 端口 11434;不运行时在线拉模型

## 脚本输入
- $1: ECS 弹性公网 IP
- $2(可选): 模型包 OBS 地址

## 交付文件
- userdata/install-model.sh
