# 将根目录 .env 中的消息平台配置同步到 data/hermes/.env
# 用法：.\scripts\sync-messaging-env.ps1

$ErrorActionPreference = 'Stop'
$ProjectRoot = Split-Path -Parent $PSScriptRoot
$RootEnv = Join-Path $ProjectRoot '.env'
$HermesEnv = Join-Path $ProjectRoot 'data\hermes\.env'

if (-not (Test-Path $RootEnv)) {
  Write-Host '[错误] 找不到 .env 文件' -ForegroundColor Red
  exit 1
}

$vars = @(
  'QQ_APP_ID', 'QQ_CLIENT_SECRET', 'QQ_ALLOWED_USERS',
  'QQ_GROUP_ALLOWED_USERS', 'QQ_PORTAL_HOST',
  'WEIXIN_ACCOUNT_ID', 'WEIXIN_TOKEN', 'WEIXIN_DM_POLICY',
  'WEIXIN_ALLOWED_USERS', 'WEIXIN_GROUP_POLICY'
)

$parsed = @{}
Get-Content $RootEnv | ForEach-Object {
  if ($_ -match '^\s*([^#][^=]+)=(.*)$') {
    $parsed[$matches[1].Trim()] = $matches[2].Trim()
  }
}

$existing = @{}
if (Test-Path $HermesEnv) {
  Get-Content $HermesEnv | ForEach-Object {
    if ($_ -match '^\s*([^#][^=]+)=(.*)$') {
      $existing[$matches[1].Trim()] = $matches[2].Trim()
    }
  }
}

foreach ($key in $vars) {
  if ($parsed.ContainsKey($key) -and $parsed[$key]) {
    $existing[$key] = $parsed[$key]
  }
}

$lines = @('# 由 sync-messaging-env.ps1 同步')
foreach ($key in ($existing.Keys | Sort-Object)) {
  $lines += "$key=$($existing[$key])"
}
Set-Content -Path $HermesEnv -Value ($lines -join "`n") -Encoding UTF8
Write-Host '[完成] 已同步消息平台配置到 data\hermes\.env' -ForegroundColor Green
