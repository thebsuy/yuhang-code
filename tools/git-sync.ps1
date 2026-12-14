# 一键同步：把当前改动提交并推送到 GitHub
#
# 用法：
#   .\tools\git-sync.ps1                      # 自动写提交信息（时间戳）并推送
#   .\tools\git-sync.ps1 -Message "加入船员系统"   # 自定义提交信息
#   .\tools\git-sync.ps1 -NoPush              # 只提交到本地，不推送
param(
    [string]$Message = "",
    [switch]$NoPush
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
Set-Location $root

if (-not (Test-Path '.git')) {
    Write-Host "这里不是 git 仓库：$root" -ForegroundColor Red
    exit 1
}

if (-not $Message) {
    $Message = "更新 " + (Get-Date).ToString('yyyy-MM-dd HH:mm')
}

git add -A

$staged = @(git diff --cached --name-only)
if ($staged.Count -eq 0) {
    Write-Host "没有需要提交的改动，仓库已是干净状态。" -ForegroundColor Yellow
    exit 0
}

Write-Host "本次提交包含 $($staged.Count) 个文件：" -ForegroundColor Cyan
$staged | Select-Object -First 25 | ForEach-Object { Write-Host ("  " + $_) }
if ($staged.Count -gt 25) { Write-Host ("  ...还有 " + ($staged.Count - 25) + " 个") }

Write-Host ("提交信息：" + $Message) -ForegroundColor Cyan
git commit -m $Message | Out-Host

if ($NoPush) {
    Write-Host "已提交到本地，未推送（-NoPush）。" -ForegroundColor Yellow
    git log --oneline -3 | Out-Host
    exit 0
}

Write-Host "正在推送到 GitHub ..." -ForegroundColor Cyan
git push 2>&1 | Out-Host
if ($LASTEXITCODE -ne 0) {
    Write-Host "推送失败：确认网络可用；若是首次使用或凭据过期，会弹出 GitHub 登录窗口，登录一次即可。" -ForegroundColor Red
    exit $LASTEXITCODE
}

Write-Host "已推送到 GitHub。" -ForegroundColor Green
git log --oneline -3 | Out-Host
