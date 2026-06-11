# 多人共用 QQ 机器人 - 配置助手脚本
# 用法：.\scripts\setup-qq-team.ps1

$ErrorActionPreference = 'Stop'
$ProjectRoot = Split-Path -Parent $PSScriptRoot
$EnvFile = Join-Path $ProjectRoot '.env'

Write-Host '=== QQ 多人共用机器人配置向导 ===' -ForegroundColor Cyan
Write-Host ''

if (-not (Test-Path $EnvFile)) {
  Write-Host '[错误] 找不到 .env，请先复制 .env.example' -ForegroundColor Red
  exit 1
}

$appId = Read-Host '请输入 QQ_APP_ID（QQ 开放平台应用 ID）'
$secret = Read-Host '请输入 QQ_CLIENT_SECRET（应用密钥）'
$sandbox = Read-Host '是否使用沙箱模式？(y/N)'
$portalHost = if ($sandbox -eq 'y' -or $sandbox -eq 'Y') { 'sandbox.q.qq.com' } else { 'q.qq.com' }

$allowAll = Read-Host '首次测试是否允许所有人私聊？(y/N)'
$allowAllVal = if ($allowAll -eq 'y' -or $allowAll -eq 'Y') { 'true' } else { 'false' }

$content = Get-Content $EnvFile -Raw
$content = $content -replace '(?m)^QQ_APP_ID=.*$', "QQ_APP_ID=$appId"
$content = $content -replace '(?m)^QQ_CLIENT_SECRET=.*$', "QQ_CLIENT_SECRET=$secret"
$content = $content -replace '(?m)^QQ_PORTAL_HOST=.*$', "QQ_PORTAL_HOST=$portalHost"
$content = $content -replace '(?m)^QQ_ALLOW_ALL_USERS=.*$', "QQ_ALLOW_ALL_USERS=$allowAllVal"
Set-Content -Path $EnvFile -Value $content -Encoding UTF8

Write-Host ''
Write-Host '[完成] 已写入 .env' -ForegroundColor Green
Write-Host ''
Write-Host '下一步：' -ForegroundColor Cyan
Write-Host '  1. docker compose restart hermes'
Write-Host '  2. 让成员私聊机器人或群内 @机器人'
Write-Host '  3. 从日志获取 OpenID：'
Write-Host '     docker compose logs hermes | Select-String qqbot'
Write-Host '  4. 将 OpenID 填入 .env 的 QQ_ALLOWED_USERS，然后再次重启'
Write-Host ''
if ($allowAllVal -eq 'true') {
  Write-Host '[提示] 当前为开放模式，上线前请设 QQ_ALLOW_ALL_USERS=false 并配置白名单' -ForegroundColor Yellow
}
