# Hermes Agent + OpenViking Docker Compose 部署方案

将 [Hermes Agent](https://github.com/NousResearch/hermes-agent)（自主 AI Agent）与 [OpenViking](https://github.com/volcengine/OpenViking)（上下文数据库 / 长期记忆）通过 Docker Compose 一键部署。

## 架构

```mermaid
flowchart LR
  User[用户 / 消息平台] --> Hermes[Hermes Agent<br/>:8642 / :9119]
  Hermes -->|记忆读写| OV[OpenViking<br/>:1933]
  OV --> Data[(data/openviking)]
  Hermes --> HData[(data/hermes)]
```

| 服务 | 镜像 | 端口 | 说明 |
|------|------|------|------|
| OpenViking | `ghcr.io/volcengine/openviking` | 1933 | API + Web Studio (`/studio`) |
| Hermes Agent | `nousresearch/hermes-agent` | 8642, 9119 | Gateway API + Dashboard |

## 前置要求

- Docker Desktop（Windows/macOS）或 Docker Engine + Compose V2（Linux）
- 至少 4 GB 可用内存
- 一个 LLM API 密钥（Anthropic 或 OpenAI）

## 快速部署

### 1. 配置环境变量

```powershell
# Windows
copy .env.example .env
notepad .env
```

```bash
# Linux/macOS
cp .env.example .env
nano .env
```

**必须修改的变量：**

- `OPENVIKING_ROOT_API_KEY` — 随机密钥，可用 `openssl rand -hex 32` 生成
- `ANTHROPIC_API_KEY` 或 `OPENAI_API_KEY` — 至少填一个
- `HERMES_DASHBOARD_BASIC_AUTH_PASSWORD` — Dashboard 登录密码（生产环境）

### 2. 运行初始化脚本

```powershell
# Windows
.\scripts\init.ps1
```

```bash
# Linux/macOS
chmod +x scripts/init.sh
./scripts/init.sh
```

脚本会自动：

- 创建 `data/openviking` 和 `data/hermes` 数据目录
- 根据 `.env` 生成 OpenViking 的 `ov.conf`
- 配置 Hermes 使用 OpenViking 作为记忆后端

### 3. 启动服务

```bash
docker compose up -d
```

### 4. 首次配置 Hermes（可选）

如果是全新部署，建议运行设置向导配置消息平台等：

```bash
docker run -it --rm \
  -v "$(pwd)/data/hermes:/opt/data" \
  nousresearch/hermes-agent setup
```

## 验证

```bash
# OpenViking 健康检查
curl http://localhost:1933/health

# Hermes 记忆后端状态
docker exec hermes hermes memory status

# 查看日志
docker compose logs -f
```

访问地址：

- OpenViking Web Studio: http://localhost:1933/studio
- Hermes Dashboard: http://localhost:9119

## 目录结构

```
hermes+ov/
├── docker-compose.yml      # 主编排文件
├── .env.example            # 环境变量模板
├── config/
│   ├── openviking/
│   │   └── ov.conf.example # OpenViking 配置模板
│   └── hermes/
│       └── config.yaml.example
├── data/                   # 持久化数据（git 忽略）
│   ├── openviking/         # ov.conf、工作区数据
│   └── hermes/             # 配置、会话、技能
└── scripts/
    ├── init.ps1            # Windows 初始化
    └── init.sh             # Linux/macOS 初始化
```

## 接入 QQ 和微信

### QQ 官方机器人（多人共用一个 Bot）

架构：一个 QQ 机器人 → 一个 Hermes → 多人通过白名单访问，每人独立会话。

1. 在 [QQ 开放平台](https://q.qq.com) 创建应用，获取 **App ID** 和 **App Secret**
2. 开启权限：C2C 私聊、群 @消息
3. 运行配置向导：

```powershell
.\scripts\setup-qq-team.ps1
docker compose restart hermes
```

4. 收集成员 OpenID（让对方先给机器人发消息，再从日志查看）：

```powershell
docker compose logs hermes | Select-String qqbot
```

5. 写入白名单并重启：

```env
QQ_ALLOWED_USERS=openid_A,openid_B,openid_C
QQ_GROUP_ALLOWED_USERS=群openid_1
QQ_ALLOW_ALL_USERS=false
```

6. 群聊中需 **@机器人** 才会触发回复

> 沙箱首次联调可设 `QQ_ALLOW_ALL_USERS=true`，正式上线务必改回 `false` 并配置白名单。

### 个人微信

1. 运行扫码登录：

```powershell
.\scripts\setup-weixin.ps1
```

2. 手机微信扫描终端二维码，选择 Weixin 平台
3. 让对方 **私聊 iLink 机器人**（不是扫你的码）
4. 从日志获取用户 ID 并加入白名单：

```powershell
docker compose logs hermes | Select-String weixin
# 编辑 .env：WEIXIN_ALLOWED_USERS=用户ID1,用户ID2
docker compose restart hermes
```

> 注意：个人微信 iLink Bot **通常无法接收普通群消息**，私聊是主要使用方式。

## 常用操作

```bash
# 停止服务
docker compose down

# 更新镜像并重启
docker compose pull && docker compose up -d

# 进入 Hermes 容器
docker exec -it hermes bash

# 进入 OpenViking 配置向导
docker exec -it openviking openviking-server init

# 配置消息平台（在 Hermes 容器内）
docker exec hermes hermes gateway setup
```

## OpenViking 配置说明

Docker 环境下 OpenViking 必须设置 `root_api_key`（已在 init 脚本中自动处理）。

如需更换 embedding / VLM 模型提供商，编辑 `data/openviking/ov.conf` 后重启：

```bash
docker compose restart openviking
```

支持的提供商包括 OpenAI、Ollama、OpenAI Codex 等，详见 [OpenViking 部署文档](https://docs.openviking.ai/en/guides/03-deployment)。

## Hermes 记忆集成

Hermes 通过以下环境变量连接 OpenViking（已自动写入 `data/hermes/.env`）：

```env
OPENVIKING_ENDPOINT=http://openviking:1933
OPENVIKING_API_KEY=<与 ov.conf 中 root_api_key 一致>
```

配置完成后，Hermes 自动获得 `viking_search`、`viking_remember`、`viking_browse` 等记忆工具。

## 安全建议

1. **Dashboard 认证** — 务必设置 `HERMES_DASHBOARD_BASIC_AUTH_USERNAME` 和 `HERMES_DASHBOARD_BASIC_AUTH_PASSWORD`
2. **API Key** — `OPENVIKING_ROOT_API_KEY` 使用强随机值，不要提交到版本控制
3. **端口暴露** — 生产环境建议通过反向代理（Nginx/Caddy）添加 HTTPS，不要直接暴露到公网
4. **数据备份** — 定期备份 `data/` 目录

## 服务器迁移部署

将本机 `data/` 目录复制到 Linux 服务器时，除配置与数据外还会带上**旧环境的运行时锁文件**，且文件属主可能与容器内用户不一致，导致 Gateway 无法启动。迁移后请按以下步骤处理。

### 1. 修正目录权限

容器内 Hermes 默认以 `HERMES_UID` / `HERMES_GID`（`.env` 中默认为 `10000`）运行。若用 `root` 复制文件，需将数据目录归属改为与 `.env` 一致：

```bash
cd ~/hermes+ov

# 查看 .env 中的 UID/GID（默认 10000）
grep HERMES_UID .env
grep HERMES_GID .env

# 修正权限（将 10000 替换为 .env 中的实际值）
docker compose stop hermes
chown -R 10000:10000 data/hermes data/openviking
chmod -R u+rwX data/hermes
```

### 2. 清理残留锁文件

以下文件记录的是**旧机器上的进程 PID**，不应随迁移保留：

```bash
rm -f data/hermes/gateway.pid
rm -f data/hermes/gateway.lock
rm -f data/hermes/gateway_state.json
rm -f data/hermes/kanban.db.init.lock
rm -f data/hermes/.local/state/hermes/gateway-locks/qqbot-appid-*.lock
```

**需保留**：`config.yaml`、`.env`、会话、记忆、技能等配置与数据目录。

### 3. 启动并验证

```bash
docker compose up -d hermes
docker compose logs hermes --tail 30
docker exec hermes hermes gateway status
```

### 迁移清单

| 类型 | 路径 | 处理 |
|------|------|------|
| 运行时锁 | `gateway.pid`、`gateway.lock`、`gateway_state.json` | 删除 |
| QQ 平台锁 | `.local/state/hermes/gateway-locks/qqbot-appid-*.lock` | 删除 |
| Kanban 锁 | `kanban.db.init.lock` | 删除 |
| 配置与数据 | `config.yaml`、`.env`、`sessions/`、`memories/` 等 | 保留 |

> 全新部署请优先运行 `scripts/init.sh`，它会自动创建目录并设置权限；直接复制 `data/` 时需手动完成上述步骤。

## 故障排查

| 问题 | 解决方案 |
|------|----------|
| OpenViking 启动失败 | 检查 `data/openviking/ov.conf` 是否存在且 `root_api_key` 已设置 |
| Hermes 记忆 403 | 确认 `OPENVIKING_API_KEY` 与 `ov.conf` 中 `root_api_key` 一致 |
| QQ Bot App ID 已被占用 | 见下方「QQ Bot 锁冲突」；多为迁移残留锁或重复启动 Gateway |
| 权限错误（Linux） | 见上方「服务器迁移部署」；或设置 `HERMES_UID` / `HERMES_GID` 与数据目录属主一致 |
| 内存不足 | 在 `.env` 中调低 `HERMES_MEMORY_LIMIT`，或禁用浏览器工具 |

### QQ Bot 锁冲突

**症状：**

```
Gateway failed to start
qqbot: QQBot app ID already in use (PID 139). Stop the other gateway first.
```

**原因：** 同一 QQ 机器人 App ID 全局只能有一个 WebSocket 连接。常见情况：

- 迁移时带上了旧环境的 `gateway-locks` 锁文件（PID 已失效）
- 容器已通过 `gateway run` 运行 Gateway，又手动执行了第二次 `gateway run`
- 本机与服务器同时部署了同一 `QQ_APP_ID`

**处理：**

```bash
docker compose stop hermes
rm -f data/hermes/gateway.pid data/hermes/gateway.lock
rm -f data/hermes/.local/state/hermes/gateway-locks/qqbot-appid-*.lock
docker compose up -d hermes
```

若旧进程仍在运行，用重启代替新建实例：

```bash
docker compose restart hermes
# 或
docker exec hermes hermes gateway restart
```

### Gateway 权限被拒绝

**症状：**

```
Permission denied: '/opt/data/.local/state/hermes/gateway-locks/qqbot-appid-....lock'
Permission denied: '/opt/data/kanban.db.init.lock'
```

**原因：** `data/hermes/` 属主为 `root`（或其他用户），与容器内 `HERMES_UID`（默认 `10000`）不一致。

**处理：**

```bash
docker compose stop hermes
chown -R 10000:10000 data/hermes
chmod -R u+rwX data/hermes
rm -f data/hermes/.local/state/hermes/gateway-locks/qqbot-appid-*.lock
rm -f data/hermes/kanban.db.init.lock
docker compose up -d hermes
```

**自检：**

```bash
ls -la data/hermes/.local/state/hermes/gateway-locks/
docker exec hermes id
```

两者 UID 应一致（默认均为 `10000`）。

## 参考链接

- [Hermes Agent 文档](https://hermes-agent.nousresearch.com/docs/user-guide/docker)
- [OpenViking 部署指南](https://docs.openviking.ai/en/guides/03-deployment)
- [Hermes × OpenViking 集成说明](https://docs.openviking.ai/en/agent-integrations/05-hermes)
"# hermes_ov_docker" 
