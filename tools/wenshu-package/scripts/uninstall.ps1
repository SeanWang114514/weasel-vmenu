$ErrorActionPreference = 'Stop'
$programFiles = ${env:ProgramFiles}
$dest = Join-Path $programFiles 'Wenshu'
$userDir = Join-Path $env:APPDATA 'Wenshu'

$id = [Security.Principal.WindowsIdentity]::GetCurrent()
$p = New-Object Security.Principal.WindowsPrincipal($id)
if (-not $p.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) { throw '请以管理员身份运行卸载脚本。' }

Get-Process -Name 'WenshuServer','WenshuDeployer' -ErrorAction SilentlyContinue | Stop-Process -Force
if (Test-Path (Join-Path $dest 'WenshuSetup.exe')) {
  $u = Start-Process -FilePath (Join-Path $dest 'WenshuSetup.exe') -ArgumentList '/u' -WorkingDirectory $dest -PassThru -Wait
  if ($u.ExitCode -ne 0) { Write-Warning "注销退出码 $($u.ExitCode)" }
}
if (Test-Path $dest) { Remove-Item -Path $dest -Recurse -Force }
Remove-Item -Path 'HKCU:\Software\Wenshu\IME' -Recurse -Force -ErrorAction SilentlyContinue
Write-Host "已卸载文枢输入法。用户数据保留在 $userDir（未删除）。"
