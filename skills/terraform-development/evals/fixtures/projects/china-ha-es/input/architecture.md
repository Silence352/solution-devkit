# 高可用 Elasticsearch 集群(中国站)

## 目标站点与区域
- 站点:中国站;Region:cn-north-4

## 已核实的区域事实
- 公共镜像:CentOS 7.6 64bit
- 规格:ES 节点 s6.xlarge.2、Kibana 节点 s6.large.2,均在售

## 资源与网络
- 新建 VPC 与子网
- 新建安全组,入方向放行:22/tcp(登录)、9200/tcp(ES API,集群内部来源)、5601/tcp(Kibana 访问)
- 3 台 ECS:1 台 es-master、1 台 Elasticsearch 数据节点、1 台 Kibana(系统盘 100 GB SAS)
- 创建反亲和策略云服务器组(anti-affinity),ECS 加入以分散部署
- EIP:es-master 与 Kibana 节点各绑定 1 个 EIP 用于外部访问(共 2 个);Elasticsearch 数据节点仅集群内部访问,不绑定 EIP
- 计费参数:默认 postPaid

## 应用部署入口
- 各节点安装脚本由发布平台管理,正式版用平台占位符,测试版用 {{userdata_url}}

## 输出
- Kibana 访问地址(http://<EIP>:5601,注明等待约 20 分钟)
- Elasticsearch 后台服务地址

## 交付文件
- 正式版:building-a-high-availability-elasticsearch-cluster.tf
- 测试版:building-a-high-availability-elasticsearch-cluster-test.tf
