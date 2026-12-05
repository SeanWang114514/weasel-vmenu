param(
  [string]$BinZip = 'D:\VibeCoding\wenshu-package\download\wenshu-ime-binaries.zip',
  [string]$RimeDll = 'D:\VibeCoding\nova-rime-build\out\src\librime\dist\lib\rime.dll',
  [string]$InstallRoot = 'D:\软件\小狼毫输入法改版\weasel-0.17.4',
  [string]$UserRoot = (Join-Path $env:APPDATA 'Rime'),
  [string]$OutDir = 'D:\VibeCoding\wenshu-package\out',
  [string]$Version = '1.0.2'
)
$ErrorActionPreference = 'Stop'

if (-not (Test-Path $BinZip)) { throw "找不到 CI 二进制包: $BinZip" }
if (-not (Test-Path $RimeDll)) { throw "找不到 rime.dll: $RimeDll" }

$stage = Join-Path $OutDir "WenshuIME-$Version"
if (Test-Path $stage) { Remove-Item $stage -Recurse -Force }
New-Item -ItemType Directory -Force -Path $stage | Out-Null

# 1. 二进制
$bin = Join-Path $stage 'bin'
New-Item -ItemType Directory -Force -Path $bin | Out-Null
$tmp = Join-Path $OutDir '_bin_extract'
if (Test-Path $tmp) { Remove-Item $tmp -Recurse -Force }
Expand-Archive -Path $BinZip -DestinationPath $tmp -Force
$wanted = @('wenshu.dll','wenshux64.dll','WenshuServer.exe','WenshuDeployer.exe','WenshuSetup.exe')
foreach ($n in $wanted) {
  $f = Get-ChildItem $tmp -Recurse -File -Filter $n | Select-Object -First 1
  if (-not $f) { throw "CI 包缺少 $n" }
  Copy-Item $f.FullName (Join-Path $bin $n) -Force
}
Copy-Item $RimeDll (Join-Path $bin 'rime.dll') -Force

# 2. 安装目录 shared 数据（Rime 自带 schema / opencc）
$shared = Join-Path $stage 'shared'
Copy-Item (Join-Path $InstallRoot 'data') $shared -Recurse -Force

# 3. 用户数据种子
$userSeed = Join-Path $stage 'user'
New-Item -ItemType Directory -Force -Path $userSeed | Out-Null
foreach ($d in @('lua','cn_dicts','en_dicts','opencc')) {
  $s = Join-Path $UserRoot $d
  if (Test-Path $s) { Copy-Item $s (Join-Path $userSeed $d) -Recurse -Force }
}
New-Item -ItemType Directory -Force -Path (Join-Path $userSeed 'nova_lm') | Out-Null
foreach ($f in @('gpt2.gguf','charmap.tsv','nova_rare.txt','nova_lexicon.txt')) {
  $s = Join-Path (Join-Path $UserRoot 'nova_lm') $f
  if (Test-Path $s) { Copy-Item $s (Join-Path $userSeed 'nova_lm') -Force }
}
$excludeFiles = @('installation.yaml','user.yaml','clipboard-cache.txt','clipboard-sync.bat','clipboard-sync.ps1','clipboard-sync-stop.ps1','num-live.log','probe-latency.log','vmenu-debug.log','voice-overlay-launch.log','voice-settings.txt')
Get-ChildItem $UserRoot -File -Force | Where-Object {
  $_.Name -notlike '*.bak*' -and $_.Name -notlike '*.log' -and $_.Extension -ne '.tmp' -and $excludeFiles -notcontains $_.Name
} | ForEach-Object { Copy-Item $_.FullName (Join-Path $userSeed $_.Name) -Force }

# voice-settings 脱敏
$voiceSrc = Join-Path $UserRoot 'voice-settings.txt'
if (Test-Path $voiceSrc) {
  $v = Get-Content $voiceSrc -Raw
  $v = [regex]::Replace($v, '(?m)^asr_api_key=.*$', 'asr_api_key=')
  Set-Content -Path (Join-Path $userSeed 'voice-settings.txt') -Value $v -NoNewline -Encoding UTF8
}

# 4. 修正硬编码的 Rime 数据路径
Get-ChildItem (Join-Path $userSeed 'lua') -Recurse -Filter '*.lua' | ForEach-Object {
  $t = Get-Content $_.FullName -Raw
  $t = $t.Replace('/Rime/', '/Wenshu/').Replace('%APPDATA%\Rime\', '%APPDATA%\Wenshu\')
  Set-Content -Path $_.FullName -Value $t -NoNewline -Encoding UTF8
}

# 5. 安装脚本
$scripts = 'D:\VibeCoding\wenshu-package\scripts'
foreach ($n in @('安装文枢输入法.bat','install.ps1','uninstall.ps1','README.txt','verify-install.bat','verify-install.ps1')) {
  Copy-Item (Join-Path $scripts $n) (Join-Path $stage $n) -Force
}

# 6. 打包
$zip = Join-Path $OutDir "WenshuIME-$Version.zip"
if (Test-Path $zip) { Remove-Item $zip -Force }
Compress-Archive -Path $stage -DestinationPath $zip -CompressionLevel Optimal -Force

$h = (Get-FileHash $zip -Algorithm SHA256).Hash
$size = (Get-Item $zip).Length
Write-Host "PACKAGE=$zip"
Write-Host "SIZE=$size"
Write-Host "SHA256=$h"
