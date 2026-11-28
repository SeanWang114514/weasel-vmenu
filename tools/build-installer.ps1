# build-installer.ps1 — 打包小狼毫改版安装包（NSIS）
# 用法:
#   powershell -ExecutionPolicy Bypass -File tools\build-installer.ps1
#   powershell -ExecutionPolicy Bypass -File tools\build-installer.ps1 -Version 0.17.4 -Build 48
#
# 前置条件:
#   1. 已用 build.bat / MSBuild 生成 output\ 下的 x64 与 Win32 产物
#      (WeaselServer.exe, WeaselDeployer.exe, WeaselSetup.exe,
#       weasel.dll, weaselx64.dll, weasel.ime, weaselx64.ime, rime.dll, WinSparkle.dll)
#   2. 已安装 NSIS 3.x（makensis.exe 在 PATH 中，或用 -Makensis 指定）

param(
  [string]$Version = "0.17.4",
  [string]$Build = "48",
  [string]$Makensis = "makensis.exe",
  [string]$OutDir = "dist",
  [string]$ProfileSrc = ""
)

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$output = Join-Path $root "output"
$stage = Join-Path $root "build\pkg\weasel"
$resource = Join-Path $root "build\pkg\resource"

if (-not (Test-Path (Join-Path $output "WeaselServer.exe"))) {
  throw "缺少 output\WeaselServer.exe，请先构建 weasel（build.bat weasel）"
}

# 1. 暂存，排除调试符号
if (Test-Path $stage) { Remove-Item $stage -Recurse -Force }
New-Item -ItemType Directory -Force -Path $stage, $resource | Out-Null
$exclude = @("*.pdb", "*.exp", "*.lib", "*.ilk", "*.obj")
Get-ChildItem $output -Recurse -File |
  Where-Object { $_.DirectoryName -notlike "*\archives*" -and -not ($exclude | Where-Object { $_.Name -like $_ }) } |
  ForEach-Object {
    $rel = $_.FullName.Substring($output.Length).TrimStart('\')
    $dest = Join-Path $stage $rel
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $dest) | Out-Null
    Copy-Item $_.FullName $dest -Force
  }
Copy-Item (Join-Path $root "resource\weasel.ico") $resource -Force
New-Item -ItemType Directory -Force -Path (Join-Path $stage "archives") | Out-Null


# 1.5 收集改版用户配置（%APPDATA%\Rime → build\pkg\weasel\profile）
# 配置源优先级: -ProfileSrc 参数 > $env:RIME_PROFILE > 仓库内 rime-sandbox > %APPDATA%\Rime
$profileSrc = if ($ProfileSrc) { $ProfileSrc } elseif ($env:RIME_PROFILE) { $env:RIME_PROFILE } elseif (Test-Path (Join-Path $root "rime-sandbox")) { Join-Path $root "rime-sandbox" } else { Join-Path $env:APPDATA "Rime" }
$profileStage = Join-Path $stage "profile"
if (Test-Path $profileSrc) {
  New-Item -ItemType Directory -Force -Path $profileStage | Out-Null
  $excludeDirs = @("build", "backup-*", "*.userdb", "__pycache__")
  robocopy $profileSrc $profileStage /E /IS /NFL /NDL /NJH /NJS /NP /XD @excludeDirs /XF clipboard-cache.txt installation.yaml user.yaml "*.pyc" | Out-Null
  if ($LASTEXITCODE -ge 8) { throw "robocopy 收集配置失败，返回码 $LASTEXITCODE" }
  Write-Host "已收集用户配置: $profileSrc"
} else {
  Write-Host "警告: 未找到 $profileSrc，安装包不含改版配置" -ForegroundColor Yellow
}

# 2. 编译
$productVersion = "$Version.$Build"
Push-Location $stage
try {
  & $Makensis "/DPRODUCT_VERSION=$productVersion" "/DWEASEL_VERSION=$Version" "/DWEASEL_BUILD=$Build" "install.nsi"
  if ($LASTEXITCODE -ne 0) { throw "makensis 失败，退出码 $LASTEXITCODE" }
} finally { Pop-Location }

# 3. 收口
$exe = Join-Path $stage "archives\weasel-$productVersion-installer.exe"
if (-not (Test-Path $exe)) { throw "未生成安装包: $exe" }
New-Item -ItemType Directory -Force -Path (Join-Path $root $OutDir) | Out-Null
$final = Join-Path $root "$OutDir\weasel-$productVersion-vmenu-installer.exe"
Copy-Item $exe $final -Force
$hash = (Get-FileHash $final -Algorithm SHA256).Hash.ToLower()
Write-Host "安装包: $final"
Write-Host "SHA256: $hash"
