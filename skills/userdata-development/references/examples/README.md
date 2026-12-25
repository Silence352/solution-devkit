# userdata 黄金样例库

派生自官方生产 userdata 语料,2026-12 快照,585 份,并按本 Skill 规则修订后收录:官方弱项一律修正,仅 7% 脚本有 `set -e`、0.9% 带 wget 重试、`echo > daemon.json` 覆盖写法,修订点在对照表标明。全部样例通过 `scripts/check_userdata.py` 检查,含 bash -n 与规则检查。

| 样例 | 站点/场景 | 覆盖要点 |
|---|---|---|
| `china-docker-compose.sh` | 中国站,单机 Docker+Compose | 预检查 root/参数/磁盘、华为云源装 Docker、SWR 加速器头部硬编码常量加合并写入 daemon.json、SWR 区域仓拉镜像带有限重试、临时文件写配置、`docker compose up` 加真实健康检查等待;EIP 为按需参数,无外部地址需求的场景删除 |
| `intl-docker-compose.sh` | 国际站,单机 Docker+Compose | 与中文版同构;对照差异:get.docker.com 安装、无需加速器、SWR 区域仓直拉 |
| `ollama-model-deploy.sh` | 双站,模型部署 | Ollama 安装加 systemd 服务、OBS 预打包模型权重避免运行时在线拉模型、API 就绪验证、幂等重跑 |
| `hwsac-progress-userdata.sh` | 双站,长部署进度 | Terraform `user_data` 内联引导契约:HWSAC_* 变量、预创建日志文件、平台 start.sh、3030 进度服务;安装脚本地址用占位符 |

## 相对官方语料的修订点

不照抄官方弱项:

| 样例 | 官方原件形态 | 修订 |
|---|---|---|
| `china-docker-compose.sh` | 官方 dify-ollama:无 `set -e`、`echo '{...}' > daemon.json` 覆盖、`while true` 无上限等待 compose | `set -euo pipefail`、daemon.json 合并写入、重试带上限与失败日志、健康检查改真实 HTTP 探测、预检查 |
| `intl-docker-compose.sh` | 官方国际站脚本普遍无重试、无预检查 | 同上 |
| `ollama-model-deploy.sh` | 官方模型脚本:直接 wget 无校验、无幂等、无 systemd 托管 | systemd 服务、幂等已装跳过、带重试下载、就绪验证 |
| `hwsac-progress-userdata.sh` | 官方 ragflow userdata 形态基本规范 | 仅把安装脚本地址改为占位符说明,结构保留 |

## 使用方式

- 新脚本按最接近的样例取骨架,替换应用名、镜像、端口、健康检查路径;
- 依赖源按 [regional-sources.md](../regional-sources.md) 的站点规则选择,中国站 Docker 必须走华为云源加 SWR 加速器或区域仓,加速器地址直接硬编码在脚本头部变量区;
- EIP 参数按 [userdata-method.md](../userdata-method.md) 的参数设计一节取舍:应用需要感知对外地址才传,纯后端服务删除;
- 交付前跑 `python3 scripts/check_userdata.py userdata/*.sh`,双版本脚本加 `--pair` 核对一致性;
- Compose 文件同目录维护时,一并跑 `docker compose config` 静态解析。
