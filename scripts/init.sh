#!/usr/bin/env bash
# Hermes + OpenViking 初始化脚本（Linux/macOS）
# 用法：chmod +x scripts/init.sh && ./scripts/init.sh

set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$PROJECT_ROOT"

echo "=== Hermes + OpenViking 部署初始化 ==="

# 1. 检查 .env 文件
if [[ ! -f .env ]]; then
  cp .env.example .env
  echo "[提示] 已创建 .env 文件，请编辑后重新运行此脚本"
  exit 1
fi

# shellcheck disable=SC1091
source .env

if [[ -z "${OPENVIKING_ROOT_API_KEY:-}" || "${OPENVIKING_ROOT_API_KEY}" == "change-me-to-a-random-secret-key" ]]; then
  echo "[错误] 请先在 .env 中设置 OPENVIKING_ROOT_API_KEY"
  exit 1
fi

# 2. 创建数据目录
mkdir -p data/openviking data/hermes
echo "[完成] 数据目录已创建"

# 3. 生成 OpenViking 配置文件
OV_CONF="data/openviking/ov.conf"
if [[ ! -f "$OV_CONF" ]]; then
  sed \
    -e "s/change-me-to-a-random-secret-key/${OPENVIKING_ROOT_API_KEY}/g" \
    -e "s/your-deepseek-api-key/${DEEPSEEK_API_KEY:-your-deepseek-api-key}/g" \
    -e "s/your-volcengine-api-key/${VOLCENGINE_API_KEY:-your-volcengine-api-key}/g" \
    -e "s|https://ark.cn-beijing.volces.com/api/v3|${VOLCENGINE_API_BASE:-https://ark.cn-beijing.volces.com/api/v3}|g" \
    -e "s/doubao-embedding-vision-251215/${VOLCENGINE_EMBEDDING_MODEL:-doubao-embedding-vision-251215}/g" \
    config/openviking/ov.conf.example > "$OV_CONF"
  echo "[完成] 已生成 OpenViking 配置: data/openviking/ov.conf"
  echo "[提示] 如需自定义 embedding/VLM 模型，请编辑 ov.conf 或运行:"
  echo "       docker exec -it openviking openviking-server init"
else
  echo "[跳过] OpenViking 配置已存在"
fi

# 4. 生成 Hermes 配置
HERMES_CONFIG="data/hermes/config.yaml"
if [[ ! -f "$HERMES_CONFIG" ]]; then
  DEEPSEEK_MODEL="${DEEPSEEK_MODEL:-deepseek-chat}"
  sed "s/deepseek-chat/${DEEPSEEK_MODEL}/g" config/hermes/config.yaml.example > "$HERMES_CONFIG"
  echo "[完成] 已生成 Hermes 配置: data/hermes/config.yaml"
else
  echo "[跳过] Hermes 配置已存在"
fi

# 5. 生成 Hermes .env 文件
HERMES_ENV="data/hermes/.env"
{
  echo "# 由 init.sh 自动生成，可按需修改"
  echo "OPENVIKING_ENDPOINT=http://openviking:1933"
  echo "OPENVIKING_API_KEY=${OPENVIKING_ROOT_API_KEY}"
  [[ -n "${DEEPSEEK_API_KEY:-}" ]] && echo "DEEPSEEK_API_KEY=${DEEPSEEK_API_KEY}"
  [[ -n "${ANTHROPIC_API_KEY:-}" ]] && echo "ANTHROPIC_API_KEY=${ANTHROPIC_API_KEY}"
  [[ -n "${OPENAI_API_KEY:-}" ]] && echo "OPENAI_API_KEY=${OPENAI_API_KEY}"
} > "$HERMES_ENV"
echo "[完成] 已生成 Hermes 环境变量: data/hermes/.env"

# Linux/macOS：设置目录权限
if [[ "$(uname -s)" != "Darwin" ]] || [[ -n "${HERMES_UID:-}" ]]; then
  HERMES_UID="${HERMES_UID:-$(id -u)}"
  HERMES_GID="${HERMES_GID:-$(id -g)}"
  chown -R "${HERMES_UID}:${HERMES_GID}" data/hermes 2>/dev/null || true
fi

echo ""
echo "=== 初始化完成 ==="
echo "下一步："
echo "  1. docker compose up -d"
echo "  2. 首次使用 Hermes 可运行设置向导："
echo "     docker run -it --rm -v \"\$(pwd)/data/hermes:/opt/data\" nousresearch/hermes-agent setup"
echo "  3. 验证 OpenViking：curl http://localhost:1933/health"
echo "  4. 验证 Hermes 记忆：docker exec hermes hermes memory status"
