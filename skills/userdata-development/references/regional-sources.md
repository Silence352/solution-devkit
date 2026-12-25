# 区域化依赖源事实库

基于 2026-12-04 采集的 SAC userdata 语料,585 份脚本提炼。所有下载地址、镜像源按目标站点和 Region 配置;先按本库取标准写法,再按项目核实。规范总则见 [userdata-method.md](userdata-method.md)。

## Docker:安装与镜像拉取

### 中国站:安装 Docker

Ubuntu/deb 写法。先装前置包——`add-apt-repository` 属于 `software-properties-common`,Ubuntu Server 默认不装;GPG key 用 keyrings 目录加 `signed-by` 指定,无弃用警告;仓库直接写 sources.list,不依赖 `add-apt-repository`,也不触发多余的 apt update:

```bash
apt-get update -y
apt-get install -y ca-certificates curl software-properties-common
install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://mirrors.huaweicloud.com/docker-ce/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
echo "deb [arch=amd64 signed-by=/etc/apt/keyrings/docker.asc] https://mirrors.huaweicloud.com/docker-ce/linux/ubuntu $(lsb_release -cs) stable" > /etc/apt/sources.list.d/docker-ce.list
apt-get update -y && apt-get install -y docker-ce docker-compose-plugin
```

要点:

- 官方旧模板未装 `software-properties-common` 直接调用 `add-apt-repository`,照抄会报 command not found。若仍用 `add-apt-repository`,必须先装该包。
- `curl | apt-key add -` 可用但每次打印弃用警告,官方旧模板多为此写法,新交付不推荐。
- 镜像站可达性实测:gpg 3.8KB、仓库索引 633KB,华为云 ECS 访问亚秒级返回。

CentOS/yum 用官方 sed 换源法:

```bash
yum-config-manager --add-repo https://download.docker.com/linux/centos/docker-ce.repo
sed -i 's+download.docker.com+repo.huaweicloud.com/docker-ce+' /etc/yum.repos.d/docker-ce.repo
yum install -y docker-ce docker-compose
```

### 中国站:镜像加速

Docker Hub 在中国大陆不可达。需要拉 Docker Hub 公共镜像时,配置 SWR 镜像加速器,合并写入 `/etc/docker/daemon.json` 后重启。加速器地址直接写在脚本头部变量区,语料公共地址实测可用,失效时从 SWR 控制台"镜像加速器"重新获取并替换。参考实现为黄金样例 `examples/china-docker-compose.sh`。

两个 r3 实测故障必须避开:

- heredoc 引号陷阱:`<<'PY'` 带引号定界符内 `${VAR}` 不展开。用 shell 直接写 JSON 时必须用无引号定界符或 printf,否则写入字面量,dockerd 拒绝启动。
- 重跑幂等:合并写入前清理既有非法 mirror 条目,无 `https?://` 前缀的坏条目会永久驻留,docker 反复起不来;docker 连续失败后 systemd 进入限速,restart 前先 `systemctl reset-failed`。

```bash
mkdir -p /etc/docker
ACCELERATOR="https://b4a1f63a156e435f9aeb797bdf515250.mirror.swr.myhuaweicloud.com"
python3 - "$ACCELERATOR" <<'PY'
import json, re, sys
path, acc = "/etc/docker/daemon.json", sys.argv[1]
try:
    cfg = json.load(open(path))
except Exception:
    cfg = {}
mirrors = [m for m in cfg.get("registry-mirrors", []) if re.match(r"^https?://", m)]
if acc not in mirrors:
    mirrors.append(acc)
cfg["registry-mirrors"] = mirrors
json.dump(cfg, open(path, "w"))
PY
systemctl daemon-reload
systemctl reset-failed docker.service || true
systemctl enable --now docker
systemctl restart docker
```

python3 分支用带引号定界符是正确的:变量通过 `sys.argv` 传入,不在 heredoc 内展开。陷阱只存在于 shell 直接写 JSON 的场景。

- 官方旧写法 `echo '{...}' > /etc/docker/daemon.json` 直接覆盖已有配置,丢 data-root 和日志限制,禁止照抄,检查脚本报错。
- 顺序:安装 Docker → 配加速器 → restart → 再 `docker pull`。

### 优先模式:SWR 区域仓直拉

能托管镜像时,把应用镜像推到部署目标区域的 SWR 组织,直接拉取,不依赖任何加速器:

```bash
docker pull swr.cn-north-4.myhuaweicloud.com/hw-sac/<app>:<version>
docker pull swr.ap-southeast-3.myhuaweicloud.com/<org>/<image>:<version>
```

每个区域有自己的 SWR 域名 `swr.<region>.myhuaweicloud.com`,方案发布时按目标区域配。Compose 文件的 `image:` 同理。两站点通用。

### 国际站:安装 Docker

```bash
curl -fsSL https://get.docker.com -o get-docker.sh && sh get-docker.sh
```

国际站拉 Docker Hub 镜像一般无需加速器;个别网络受限区域可用项目核实的 SWR 区域仓直拉兜底。

### 禁止

- 第三方公共加速器如 `docker.1ms.run`、`docker.wangzhou3.top` 不进交付脚本,检查脚本报错。

## OS 软件源与语言运行时

- 中国站 apt/yum 统一走华为云开源镜像站 `mirrors.huaweicloud.com`,语料 54 处;pip 用 `pip config set global.index-url https://repo.huaweicloud.com/repository/pypi/simple` 或命令行 `-i`。
- GitHub 项目源码:中国站方案用 gitee 镜像,语料 45 处,固定 tag 并 `--depth=1`;国际站直接 GitHub 并固定 tag。
- 二进制如 ollama、node 优先华为云 OBS 托管地址;无托管时用官方发布 URL,版本固定并带重试。

## 应用文件与模型权重

- 官方 OBS 桶地址模式:`https://documentation-samples[-N].obs.<region>.myhuaweicloud.com/solution-as-code-publicbucket/...` 与 `.../solution-as-code-moudle/...`。官方桶路径里 `moudle` 拼写历史上确实存在,是真实路径不是笔误;新交付仍按项目实际桶路径核实,不要凭拼写推断。
- 打包预置优于在线下载:应用离线安装包、容器镜像、模型权重均从 OBS 预打包,下载后校验再解压。Ollama 模型权重官方模式:tar 从 OBS 下载后解压到 `/usr/share/ollama/.ollama/models/`,避免运行时在线拉模型。
- 下载一律有限重试:`curl -fsSL --retry 5 --connect-timeout 15` 或 `wget --tries=5 -T 15`。语料中仅 0.9% 脚本带 wget 重试,这是官方弱项,交付脚本必须带。

## 部署进度包装器

长部署方案集成 RFS 部署进度服务时,内联 `user_data` 负责四件事,参考 `examples/hwsac-progress-userdata.sh`:

1. 设置 `HWSAC_SCRIPT_FILE`、`HWSAC_SCRIPT_ARGS`、`HWSAC_LOG_FILE`、`HWSAC_LOG_LINES`、`HWSAC_SERVICE_URL`;
2. 预创建日志文件,避免进度服务启动时文件不存在;
3. 下载并运行平台 `start.sh`,自解压 log_server,监听 3030,浏览器读日志进度;
4. `start.sh` 是平台资产,不自行改写;安装脚本正常写日志到 `HWSAC_LOG_FILE` 即被采集。

`start.sh` 下载地址,语料 7 处引用均为同一地址,跨站点方案复用:

```
https://documentation-samples.obs.cn-north-4.myhuaweicloud.com/solution-as-code-publicbucket/solution-as-code-moudle/deploy-status/start.sh
```

同目录的 `log_server.zip` 由 start.sh 自行下载,无需单独引用。按项目核实后直接写入 `user_data`;平台发布方统一管理地址时再升级为占位符或变量,不是默认要求。

### 平台行为契约

以下三点读 server.py 源码核实,写 userdata 前必知:

1. 安装脚本由 server.py 下载并执行,user_data 里不要重复拉取执行。start.sh 启动的 server.py 会自行 wget 下载 `HWSAC_SCRIPT_FILE` 指向的安装脚本并 bash 执行,自动传 `HWSAC_SCRIPT_ARGS`。user_data 内联引导只设置环境变量并运行 start.sh;若再自行 wget 加 bash 执行安装脚本,会导致双重执行,幂等被打破。
2. 部署成功后 5 分钟自动关停 3030 服务。server.py 监视安装脚本退出码,成功后 5 分钟 graceful shutdown;"3030 消失"是设计行为,不是故障,排障时不要把端口关闭误判为部署失败。失败时同样延迟关停,先把终态事件发给 SSE 客户端。
3. 进度接口是 SSE `GET /api/progress`,流式推送进度百分比与日志行,不是 `/status` 或 `/logs` 等常见猜测路径。进度页空白时先核对该路径与安全组 3030 入方向;另有 `POST /api/shutdown` 主动关停。

3030 端口与进度 URL 输出在正式版和测试版都保留,入方向 CIDR 按 [双版本规则](../../terraform-development/references/dual-version.md) 配置。
