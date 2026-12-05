$ErrorActionPreference = 'Stop'
$src = $PSScriptRoot
$programFiles = ${env:ProgramFiles}
if ([Environment]::Is64BitOperatingSystem -and ${env:ProgramFiles(x86)}) { $programFiles = ${env:ProgramFiles} }
$dest = Join-Path $programFiles 'Wenshu'
$userDir = Join-Path $env:APPDATA 'Wenshu'

function Assert-Admin {
  $id = [Security.Principal.WindowsIdentity]::GetCurrent()
  $p = New-Object Security.Principal.WindowsPrincipal($id)
  if (-not $p.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    throw '请以管理员身份运行「安装文枢输入法.bat」。'
  }
}

Assert-Admin
Write-Host "安装目录: $dest"
Write-Host "用户数据: $userDir"

Get-Process -Name 'WenshuServer','WenshuDeployer' -ErrorAction SilentlyContinue | Stop-Process -Force
Start-Sleep -Milliseconds 500

New-Item -ItemType Directory -Force -Path $dest | Out-Null
Copy-Item -Path (Join-Path $src 'bin\*') -Destination $dest -Recurse -Force
New-Item -ItemType Directory -Force -Path (Join-Path $dest 'data') | Out-Null
Copy-Item -Path (Join-Path $src 'shared\*') -Destination (Join-Path $dest 'data') -Recurse -Force

New-Item -ItemType Directory -Force -Path $userDir | Out-Null
$preserve = @('*.custom.yaml','custom_phrase.txt','num_phrase.txt','voice-settings.txt','*-settings.txt','nova-debug.txt')
$preserveNames = @()
foreach ($g in $preserve) { $preserveNames += (Get-ChildItem -Path (Join-Path $src 'user') -Filter $g -File -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Name) }
$preserveNames = $preserveNames | Sort-Object -Unique
Get-ChildItem -Path (Join-Path $src 'user') -Force | ForEach-Object {
  $target = Join-Path $userDir $_.Name
  if ($_.PSIsContainer) {
    Copy-Item -Path $_.FullName -Destination $target -Recurse -Force
  } elseif ($preserveNames -contains $_.Name -and (Test-Path $target)) {
    Write-Host "保留用户文件: $($_.Name)"
  } else {
    Copy-Item -Path $_.FullName -Destination $target -Force
  }
}

$imeKey = 'HKCU:\Software\Wenshu\IME'
New-Item -Path $imeKey -Force | Out-Null
New-ItemProperty -Path $imeKey -Name 'RimeUserDir' -Value $userDir -PropertyType String -Force | Out-Null
New-ItemProperty -Path $imeKey -Name 'Hant' -Value 0 -PropertyType DWord -Force | Out-Null

function Invoke-Native {
  param([string]$Exe, [string]$Arguments, [int]$TimeoutSec = 300)
  $psi = New-Object System.Diagnostics.ProcessStartInfo
  $psi.FileName = $Exe
  $psi.Arguments = $Arguments
  $psi.WorkingDirectory = Split-Path $Exe
  $psi.UseShellExecute = $false
  $proc = [System.Diagnostics.Process]::Start($psi)
  if (-not $proc.WaitForExit($TimeoutSec * 1000)) {
    try { $proc.Kill() } catch {}
    throw "超时: $Exe $Arguments"
  }
  return $proc.ExitCode
}

Write-Host '注册 TSF 输入法...'
$setup = Join-Path $dest 'WenshuSetup.exe'
$code = Invoke-Native $setup '/s'
if ($code -ne 0) { throw "WenshuSetup 注册失败，退出码 $code" }

# WenshuSetup 会读旧 RimeUserDir 再写回；注册后强制纠正一次，避免沿用到旧目录
New-ItemProperty -Path $imeKey -Name 'RimeUserDir' -Value $userDir -PropertyType String -Force | Out-Null
New-ItemProperty -Path $imeKey -Name 'Hant' -Value 0 -PropertyType DWord -Force | Out-Null

Write-Host '部署 Rime 配置与 GPT-2 模型...'
$deployer = Join-Path $dest 'WenshuDeployer.exe'
if (Test-Path $deployer) {
  $code2 = Invoke-Native $deployer '/deploy'
  if ($code2 -ne 0) { Write-Warning "WenshuDeployer 退出码 $code2，可稍后手动部署" }
}

Write-Host '启动文枢输入法服务...'
$server = Join-Path $dest 'WenshuServer.exe'
Start-Process -FilePath $server -WorkingDirectory $dest | Out-Null

Write-Host '安装完成。请在 设置 → 时间和语言 → 语言 → 中文 → 键盘 中添加「文枢」。'
