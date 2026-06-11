# 微信（Weixin）扫码登录脚本
# 用法：.\scripts\setup-weixin.ps1
# 说明：个人微信通过 iLink Bot API 接入，需手机微信扫码授权

$ErrorActionPreference = 'Stop'
$ProjectRoot = Split-Path -Parent $PSScriptRoot

Write-Host '=== 微信 iLink Bot 扫码登录 ===' -ForegroundColor Cyan
Write-Host ''
Write-Host '注意事项：' -ForegroundColor Yellow
Write-Host '  1. 登录的是 iLink 机器人身份，不是普通微信号'
Write-Host '  2. 其他人需私聊该机器人（不能扫你的码）'
Write-Host '  3. 普通微信群消息通常无法接收'
Write-Host ''

# 确保 Hermes 容器在运行
$running = docker ps --filter 'name=hermes' --format '{{.Names}}' 2>$null
if (-not $running) {
  Write-Host '[提示] Hermes 容器未运行，正在启动...' -ForegroundColor Yellow
  Set-Location $ProjectRoot
  docker compose up -d hermes
  Start-Sleep -Seconds 10
}

Write-Host '即将进入交互式设置向导，请选择 Weixin 并按提示扫码...' -ForegroundColor Green
Write-Host ''

docker exec -it hermes hermes gateway setup

Write-Host ''
Write-Host '=== 扫码完成 ===' -ForegroundColor Cyan
Write-Host '下一步：'
Write-Host '  1. 将 WEIXIN_ACCOUNT_ID 和 WEIXIN_TOKEN 写入 .env（向导可能已自动保存到 data/hermes/）'
Write-Host '  2. 让对方给 iLink 机器人发私聊，从日志获取用户 ID：'
Write-Host '     docker compose logs hermes | Select-String weixin'
Write-Host '  3. 把用户 ID 加入 .env 的 WEIXIN_ALLOWED_USERS'
Write-Host '  4. 重启：docker compose restart hermes'
