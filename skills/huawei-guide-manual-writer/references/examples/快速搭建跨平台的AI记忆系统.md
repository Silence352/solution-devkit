# 快速搭建跨平台的AI记忆系统

> 合并自华为云帮助中心 aims-aislt 八个页面(2026-08-13 发布,现网最新代际)。

---

## 方案概述

#### 应用场景
该解决方案帮助您快速搭建基于华为云Flexus云服务器X实例的 Mem0 记忆服务和 MCP 网关。Mem0 是一个为大语言模型（LLM）设计的长期记忆系统，旨在解决传统 LLM 在多轮对话中记忆能力不足的问题，并提供可视化的记忆管理平台。
#### 方案架构
该解决方案部署架构如下图所示：
图1方案架构   
![](https://support.huaweicloud.com/aims-aislt/zh-cn_image_0000002750490713.jpg "点击放大")
该解决方案将会部署如下资源：
- 创建一个[虚拟私有云 VPC](https://www.huaweicloud.com/product/vpc.html)：用于承载Flexus云服务器X实例网络访问。
- 创建一台[Flexus云服务器X实例](https://www.huaweicloud.com/product/flexus-x.html) ：用于搭建 Mem0 Self-Hosted Server、Dashboard、MCP 适配层和 Nginx 服务。
- 创建一个[弹性公网IP EIP](https://www.huaweicloud.com/product/eip.html)：用于提供访问公网和被公网访问能力。
#### 方案优势
- 开源自托管，数据主权完全可控 Apache-2.0 协议，部署在华为云自有Flexus云服务器X实例上，数据不出境、不落第三方，满足金融、政务等合规要求。
  

- 一键部署，开箱即用 一键轻松部署，即可完成华为云资源创建、Docker Compose 构建以及 MCP 网关启动。部署后可直接通过可视化界面配置模型并接入客户端，无需输入一行代码。
  

- 模型适配，支持自定义模型 支持配置 OpenAI compatible 协议的 Embedding 和 LLM 模型，可根据需要自行选择模型。
  
 
#### 约束与限制
- 该解决方案部署前，需注册华为账号并开通华为云，完成实名认证，且账号不能处于欠费或冻结状态。如果计费模式选择"包年包月"，请确保账户余额充足以便一键部署资源的时候可以自动支付；或者在一键部署的过程进入[费用中心](https://account.huaweicloud.com/usercenter/?agencyId=#/userindex/allview)，找到"待支付订单"并手动完成支付。

- 本内容可能包含第三方开源软件、组件或框架的技术说明与配置示例，请您独立评估并自主决定是否使用，华为云不就第三方软件的功能、性能、安全性、兼容性或合规性作出任何保证。第三方软件知识产权归各自权利人所有，您应严格遵守适用的开源许可证条款（如 MIT、Apache 2.0 等），确保不侵犯任何第三方合法权益，并自行负责安全评估与漏洞管理。因您使用本方案提及的任何第三方软件产生的直接或间接损失（包括但不限于数据丢失、业务中断、安全事件、知识产权纠纷、合规处罚等），华为云及其关联方不承担任何责任。本方案对第三方软件的提及不构成认可或背书，亦不代表华为云与第三方权利人存在任何授权或合作关系。
 

---

## 资源和成本规划

该解决方案主要部署如下资源，不同产品的花费仅供参考，实际以收费账单为准，具体请参考华为云[官网价格](https://www.huaweicloud.com/pricing.html?tab=detail#/ocr)：
表1资源和成本规划(按需计费) 
| 华为云服务             | 配置示例                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                         | 数量 | 一次完整流程预估（1小时）花费     |
|:---|:---|:---|:---|
| 虚拟私有云 VPC       | - VPC网段：172.16.0.0/16  - 区域：华北-北京四                                                                                                                                                                                                                                                                                                                                                                                                                | 1个 | 0.00元               |
| 子网 Subnet        | - 子网网段：172.16.1.0/24  - 区域：华北-北京四                                                                                                                                                                                                                                                                                                                                                                                                                           | 1个  | 0.00元               |
| 安全组 SecurityGroup | - 配置端口22允许Cloud Shell 登录：121.36.59.153/32  - 开放端口3030查看Mem0服务部署进度：0.0.0.0/0  - 开放端口8765允许访问Mem0 MCP服务：0.0.0.0/0  - 开放端口3000访问Mem0 Dashboard服务：0.0.0.0/0  - 区域：华北-北京四                                                                                                                           | 1个 | 0.00元               |
| Flexus云服务器X实例  | - 按需计费：0.702元/小时  - 区域：华北-北京四  - 计费模式：按需计费  - 规格：Flexus云服务器X实例 \| 性能模式（关闭）\| x1.4u.8g \| 4核 \| 8 GB  - 镜像：Ubuntu 22.04 64bit  - 系统盘：超高IO \| 100GB  - 数据盘：超高IO \| 80GB   | 1台   | 0.702元              |
| 弹性公网IP EIP      | - 按需计费：0.8元/GB  - 区域：华北-北京四  - 计费模式：按需计费  - 线路：动态BGP  - 公网带宽：按流量计费  - 带宽大小：300Mbit/s                                                                                                                                          | 1个 | 0.8元/GB               |
| 合计              | -                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                            |                              | 0.702元+ 弹性公网IP EIP费用 |
   
 表2资源和成本规划(包年包月) 
| 华为云服务              | 配置示例                                                                                                                                                                                                                                                                                                                                                                                                                                                                              | 数量  | 每月预估花费          |
|:---|:---|:---|:---|
| 虚拟私有云 VPC           | - VPC网段：172.16.0.0/16  - 区域：华北-北京四                                                                                                                                                                                                                                                                                                                                          | 1个  | 0.00元              |
| 子网 Subnet          | - 子网网段：172.16.1.0/24  - 区域：华北-北京四                                                                                                                                                                                                                                                                                                                                  | 1个  | 0.00元            |
| 安全组 SecurityGroup | - 配置端口22允许Cloud Shell 登录：121.36.59.153/32  - 开放端口3030查看Mem0服务部署进度：0.0.0.0/0  - 开放端口8765允许访问Mem0 MCP服务：0.0.0.0/0  - 开放端口3000访问Mem0 Dashboard服务：0.0.0.0/0  - 区域：华北-北京四                           | 1个 | 0.00元             |
| Flexus云服务器X实例       | - 区域：华北-北京四  - 计费模式：包年包月  - 规格：Flexus云服务器X实例 \| 性能模式（关闭）\| x1.4u.8g \| 4核 \| 8 GB  - 镜像：Ubuntu 22.04 64bit  - 系统盘：超高IO \| 100GB  - 数据盘：超高IO \| 80GB   | 1台 | 396元             |
| 弹性公网IP EIP        | - 按需计费：0.8元/GB  - 区域：华北-北京四  - 计费模式：按需计费  - 线路：动态BGP  - 公网带宽：按流量计费  - 带宽大小：300Mbit/s                                                               | 1个   | 0.8元/GB           |
| 合计                | -                                                                                                                                                                                                                                                                                                                                                                                                                                                                                  |                               | 396元+ 弹性公网IP EIP费用 |
   

---

## 准备工作

#### 创建rf_admin_trust委托（可选）
![](https://support.huaweicloud.com/aims-aislt/public_sys-resources/note_3.0-zh-cn.png)
当您使用新注册的华为云账号时，则无需执行该准备工作，如果您使用的是IAM用户账户，请确认您是否在admin用户组中，如果您不在admin组中，则需要为您的账号[授予相关权限](https://support.huaweicloud.com/usermanual-iam/iam_01_0652.html)，并完成以下准备工作。
1. 进入华为云官网，打开[控制台管理](https://console.huaweicloud.com/console/#/home)界面，鼠标移动至个人账号处，打开"统一身份认证"菜单。
   
   图1控制台管理界面   
   ![](https://support.huaweicloud.com/aims-aislt/zh-cn_image_0000002705457645.png "点击放大")
   图2统一身份认证菜单   
   ![](https://support.huaweicloud.com/aims-aislt/zh-cn_image_0000002710210271.png "点击放大")
   
   
2. 进入"委托"菜单，搜索"rf_admin_trust"委托。 
   图3委托列表   
   ![](https://support.huaweicloud.com/aims-aislt/zh-cn_image_0000002705457647.png "点击放大")
   - 如果委托存在，则不用执行接下来的创建委托的步骤
   
   - 如果委托不存在时执行接下来的步骤创建委托
   
   
   
   
3. 单击步骤2界面中的"创建委托"按钮，在委托名称中输入"rf_admin_trust"，委托类型选择"云服务"，输入"RFS"，单击"下一步"。 
   图4创建委托   
   ![](https://support.huaweicloud.com/aims-aislt/zh-cn_image_0000002705297795.png "点击放大")
   
   
4. 在搜索框中输入"Tenant Administrator"并勾选搜索结果，单击"下一步"。 
   图5选择策略   
   ![](https://support.huaweicloud.com/aims-aislt/zh-cn_image_0000002705297791.png "点击放大")
   
   
5. 选择"所有资源"，并单击下一步完成配置。 
   图6设置授权范围   
   ![](https://support.huaweicloud.com/aims-aislt/zh-cn_image_0000002705297793.png "点击放大")
   
   
6. "委托"列表中出现"rf_admin_trust"委托则创建成功。 
   图7委托列表   
   ![](https://support.huaweicloud.com/aims-aislt/zh-cn_image_0000002680690344.png "点击放大")
   
   
 

---

## 快速部署

本章节帮助用户高效地部署"跨平台的AI记忆系统"解决方案。一键部署该解决方案时，参照本章节中的步骤和说明进行操作，即可完成快速部署。
1. 在"跨平台的AI记忆系统"解决方案页面，单击"开始部署"，进入解决方案部署页。勾选"我已阅读"，单击"开始部署"。 
   图1解决方案部署页   
   ![](https://support.huaweicloud.com/aims-aislt/zh-cn_image_0000002784043677.png "点击放大")
   
   
2. 进入解决方案购买页面，设置基础配置。 
   图2基础配置   
   ![](https://support.huaweicloud.com/aims-aislt/zh-cn_image_0000002784005295.png)
   表1基础配置说明 
   | 参数     | 说明                                                                                                                                                                                                                                                                                                                                   |
   |:---|:---|
   | 计费模式  | 根据业务特点选择适用的计费模式。 - 包年/包月是预付费模式，按购买周期计费，适用于可预估资源使用周期的场景，价格比按需计费模式更优惠。  - 按需计费是后付费模式，按资源的实际使用时长计费，可以随时开通、删除。   说明： 仅对解决方案中支持该计费模式的服务或资源生效，例如选择了包年/包月计费模式，弹性公网IP仍会按实际使用的流量计费。详情请查看具体服务的配置项。 |
   | 区域      | 请就近选择靠近您业务的区域，可以降低网络时延，提高访问速度。创建后无法更换区域，请谨慎选择。                                                                                                                                                                                                                                                                                        |
   | 解决方案名称 | 系统自动生成，建议自定义为方便您识别的解决方案名称。 支持添加描述，可填写解决方案的更多相关信息。                                                                                                                                                                                                                                                             |
   | 购买时长   | 单次购买最短为1个月，最长为3年。                                                                                                                                                                                                                                                                                                                      |
      
   
   
3. Flexus云服务器X实例配置，用于部署AI记忆系统。 
   图3Flexus云服务器X实例配置   
   ![](https://support.huaweicloud.com/aims-aislt/zh-cn_image_0000002778624341.png "点击放大")
   表2Flexus云服务器X实例配置说明 
   | 参数    | 说明                                                                                                                |
   |:---|:---|
   | 规格   | 请根据业务需要选择合适的规格。单击![](https://support.huaweicloud.com/aims-aislt/zh-cn_image_0000002784046349.png)可调整CPU/内存配比、数据盘容量。 |
   | 密码   | 设置云服务器密码。长度为8\~26位，密码至少必须包含大写字母、小写字母、数字和特殊字符（\~!@#$\^\*-=_+,?）。用户名默认为root。                                           |
   | 购买数量 | 不支持修改，默认购买数量为1。                                                                                                     |
      
   
   
4. 设置弹性公网 IP配置。 
   图4弹性公网 IP配置   
   ![](https://support.huaweicloud.com/aims-aislt/zh-cn_image_0000002754570252.png "点击放大")
   表3弹性公网 IP配置说明 
   | 参数    | 说明                                                   |
   |:---|:---|
   | 线路    | 默认全动态BGP：可根据设定的寻路协议实时自动优化调整网络结构，以保证客户网络的持续稳定和高效运行。 |
   | 公网带宽 | 默认按流量计费：按照实际使用的流量来计费。                                |
   | 带宽大小 | 根据业务需要，选择所需的带宽大小。单位：Mbit/s，取值范围：1\~300Mbit/s。      |
   | 购买数量  | 不支持修改，默认购买数量为1。                                    |
      
   
   
5. 单击"一键部署"，系统将通过自动支付完成扣款，请确保账户余额充足。
6. （可选）如果计费模式选择"包年包月"，在余额不充足的情况下（所需总费用请参考[资源和成本规划表2](https://support.huaweicloud.com/aims-aislt/aims_02.html#aims_02__table6111265509)）请及时登录费用中心，手动完成待支付订单的费用支付。
7. 待"事件"页面出现"Apply required resource success"，表示该解决方案已经部署完成。 
   图5部署完成界面   
   ![](https://support.huaweicloud.com/aims-aislt/zh-cn_image_0000002710369555.png "点击放大")
   
   
8. 刷新页面，在"输出"页面查看访问链接。
   
   图6查看访问链接   
   ![](https://support.huaweicloud.com/aims-aislt/zh-cn_image_0000002719076450.png "点击放大")
   
   
9. 输入mem0_deployment_progress的3030端口链接，实时查看部署进度。请耐心等待5\~10分钟左右（受网络波动影响），待应用下载成功。 
   图7实时查看部署进度   
   ![](https://support.huaweicloud.com/aims-aislt/zh-cn_image_0000002710209701.png "点击放大")
   
   
10. 服务部署完成，点击进入服务，登录Dashboard对项目进行配置，具体请参见[开始使用](https://support.huaweicloud.com/aims-aislt/aims_06.html)。
    
    图8部署完成，进入服务   
    ![](https://support.huaweicloud.com/aims-aislt/zh-cn_image_0000002680529914.png "点击放大")
    
    
 

---

## 开始使用

![](https://support.huaweicloud.com/aims-aislt/public_sys-resources/note_3.0-zh-cn.png)
- 有关 Mem0 详细使用指导请参考 [Mem0 说明文档](https://docs.mem0.ai/introduction)
- 该解决方案使用22端口用来远程登录Flexus云服务器X实例，默认对Cloudshell出口IP放开
- 方案通过 3000 端口提供 Mem0 控制台访问，默认开放0.0.0.0/0全网访问。生产环境基于最小权限原则调整网络策略，仅允许运维网段、后端业务网段访问该端口，收紧访问权限，消除未授权访问风险
- 涉及到的 Mem0 业务端口如下：
  - 3000：访问 Mem0 服务控制台端口
  
  - 8765：访问 MCP 服务端口
   
 
#### 安全组规则修改
安全组实际是网络流量访问策略，包括网络流量入方向规则和出方向规则，通过这些规则为安全组内具有相同保护需求并且相互信任的云服务器、云容器、云数据库等实例提供安全保护。
如果您的实例关联的安全组策略无法满足使用需求，比如需要添加、修改、删除某个TCP端口，请参考以下内容进行修改。
- 添加安全组规则：根据业务使用需求需要开放某个TCP端口，请参考**[添加安全组规则](https://support.huaweicloud.com/usermanual-vpc/zh-cn_topic_0030969470.html)**添加入方向规则，打开指定的TCP端口。
- 修改安全组规则：安全组规则设置不当会造成严重的安全隐患。您可以参考**[修改安全组规则](https://support.huaweicloud.com/usermanual-vpc/vpc_SecurityGroup_0005.html)**，来修改安全组中不合理的规则，保证云服务器等实例的网络安全。
- 删除安全组规则：当安全组规则入方向、出方向源地址/目的地址有变化时，或者不需要开放某个端口时，您可以参考**[删除安全组规则](https://support.huaweicloud.com/usermanual-vpc/vpc_SecurityGroup_0006.html)**进行安全组规则删除。
 
#### Mem0 服务端控制台配置
1. 输入dashboard_local_endpoint的3000端口的链接，参考[快速部署步骤8](https://support.huaweicloud.com/aims-aislt/aims_05.html#aims_05__li13144142215158)，或点击部署完成后的["进入服务"](https://support.huaweicloud.com/aims-aislt/aims_05.html#aims_05__fig197001742202415)，登录 Mem0 可视化控制台，输入用户名、邮箱、密码进行管理员账号注册。
   
   图1管理员账号创建界面   
   ![](https://support.huaweicloud.com/aims-aislt/zh-cn_image_0000002710369557.png "点击放大")
   
   
2. 配置 Embedding 和 LLM 模型供应商，可通过[华为云 MaaS 平台](https://www.huaweicloud.com/product/modelarts/studio.html)申请 API Key 进行配置。
   
   图2模型供应商配置界面
   ![](https://support.huaweicloud.com/aims-aislt/zh-cn_image_0000002679712882.png "点击放大")
   
   
3. 设置 key 标签，生成 API key，用于后续访问 MCP 服务，生成的第一个 API key，请复制保存。 
   图3Mem0 API key 生成   
   ![](https://support.huaweicloud.com/aims-aislt/zh-cn_image_0000002680689778.png "点击放大")
   图4API Key生成成功   
   ![](https://support.huaweicloud.com/aims-aislt/zh-cn_image_0000002710209705.png "点击放大")
   
   
4. 配置使用场景，用于提示大语言模型，可选择跳过。 
   图5配置使用场景
   ![](https://support.huaweicloud.com/aims-aislt/zh-cn_image_0000002709432843.png "点击放大")
   
   
5. 运行配置测试，出现"Memory created successfully"表示配置设置成功。 
   图6配置设置成功   
   ![](https://support.huaweicloud.com/aims-aislt/zh-cn_image_0000002749256071.png)
   
   
6. 认识控制台内容。 
   图7Memories 界面将展示存储的所有记忆   
   ![](https://support.huaweicloud.com/aims-aislt/zh-cn_image_0000002710369559.png "点击放大")
   图8API Keys 界面提供 API Keys 的创建和管理，各 API Key 下的 Memories 数据相互隔离，不可跨 Key 访问
   ![](https://support.huaweicloud.com/aims-aislt/zh-cn_image_0000002709312681.png "点击放大")
   图9Configuration 界面提供 Embedding 和 LLM 模型供应商的配置   
   ![](https://support.huaweicloud.com/aims-aislt/zh-cn_image_0000002709402035.png "点击放大")
   
   
 
#### 配置客户端 MCP 接入 Mem0
本案例以华为云码道和 Cherry Studio 为例，配置 MCP 接入刚刚创建好的 Mem0 服务。
- 华为云码道
1. 点击右上角设置图标，进入 MCP 工具，进行 MCP 配置。 
   图10点击右上角设置界面   
   ![](https://support.huaweicloud.com/aims-aislt/zh-cn_image_0000002680689780.png "点击放大")
   图11进入 MCP 工具，点击右上角配置 MCP   
   ![](https://support.huaweicloud.com/aims-aislt/zh-cn_image_0000002679523872.png "点击放大")
   
   
2. 按照如下格式进行 mcpServers 配置。将\<EIP\>和\<Mem0 API Key\>替换为实际值。 
   ```
   {
     "mcpServers": {
       "mem0": {
         "url": "http://<EIP>:8765/mcp",
         "type": "streamableHttp",
         "headers": {
           "Authorization": "Bearer <Mem0 API Key>"
         },
         "timeout": 60
       }
     }
   }
   ```
   图12配置 mcp_settings.json 文件
   ![](https://support.huaweicloud.com/aims-aislt/zh-cn_image_0000002709285241.png "点击放大")
   
   
3. 保存后返回 MCP 工具界面，成功返回工具列表说明配置成功。 
   图13成功看到 Mem0 服务，并返回了工具列表   
   ![](https://support.huaweicloud.com/aims-aislt/zh-cn_image_0000002709407243.png "点击放大")
   
   
- Cherry Studio
1. 进入 Cherry Studio 设置，点击 MCP ，点击添加-快速创建。 
   图14在 Cherry Studio 中快速创建 MCP 服务   
   ![](https://support.huaweicloud.com/aims-aislt/zh-cn_image_0000002709291291.png "点击放大")
   
   
2. 填写 MCP 名称 Mem0，类型选择可流式传输的 HTTP(streamableHttp)，填写URL为http://\<EIP\>:8765，并在高级设置-请求头中配置Authorization。 
   图15快速创建 MCP 配置   
   ![](https://support.huaweicloud.com/aims-aislt/zh-cn_image_0000002709292411.png "点击放大")
   
   
3. 添加后启用 Mem0 MCP服务器，显示已连接并成功返回工具列表，表示配置成功。 
   图16快速创建 MCP 配置   
   ![](https://support.huaweicloud.com/aims-aislt/zh-cn_image_0000002710209707.png "点击放大")
   
   
 

---

## 快速卸载

1. 登录[资源编排服务 RFS](https://console.huaweicloud.com/rf/#/console/overview)，单击进入"资源栈"，单击该方案堆栈后的"删除"。
   
   图1一键卸载   
   ![](https://support.huaweicloud.com/aims-aislt/zh-cn_image_0000002748999004.png "点击放大")
   
   
2. 在弹出的删除堆栈确认框中，输入DELETE ，单击"确定"，即可卸载解决方案。 
   图2删除堆栈确认   
   ![](https://support.huaweicloud.com/aims-aislt/zh-cn_image_0000002749159454.png)
   
   
 

---

## 附录

#### 名词解释
基本概念、云服务简介、专有名词解释
- Flexus云服务器X实例：Flexus云服务器X实例是新一代面向中小企业和开发者打造的柔性算力云服务器。Flexus云服务器X实例功能接近ECS， 同时还具备独有特点，例如Flexus云服务器X实例具有更灵活的vCPU内存配比、支持热变配不中断业务变更规格、支持性能模式等。
- 弹性公网 EIP：提供独立的公网IP资源，包括公网IP地址与公网出口带宽服务。可以与弹性云服务器、裸金属服务器、虚拟VIP、弹性负载均衡、NAT网关等资源灵活地绑定及解绑。
 

---

## 修订记录

| 发布日期       | 修订记录     |
|:---|:---|
| 2026-08-13 | 第一次正式发布。 |
   
