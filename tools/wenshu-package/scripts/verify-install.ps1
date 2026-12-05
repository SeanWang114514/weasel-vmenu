$ErrorActionPreference = 'Continue'
$clsid = '{5FF6AD10-5FCD-4B90-9B5F-F4FF59DCB59E}'
$progDir = Join-Path $env:ProgramFiles 'Wenshu'
$imeKey = 'HKCU:\Software\Wenshu\IME'
$userDir = $null
if (Test-Path $imeKey) { $userDir = (Get-ItemProperty $imeKey -ErrorAction SilentlyContinue).RimeUserDir }
if (-not $userDir) { $userDir = Join-Path $env:APPDATA 'Wenshu' }
function Yes([bool]$v){ if($v){'YES'}else{'NO'} }
"== 文枢输入法安装自检 =="
"时间: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
"管理员: $(Yes ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator))"
"HKLM Software\Wenshu\IME : $(Yes ((Test-Path 'HKLM:\SOFTWARE\Wenshu\IME') -or (Test-Path 'HKLM:\SOFTWARE\WOW6432Node\Wenshu\IME')))"
"HKCU Software\Wenshu\IME : $(Yes (Test-Path 'HKCU:\Software\Wenshu\IME'))"
"TSF CLSID 注册          : $(Yes (Test-Path ("Registry::HKEY_CLASSES_ROOT\CLSID\$clsid")))"
if(Test-Path ("Registry::HKEY_CLASSES_ROOT\CLSID\$clsid\InprocServer32")){
  "InprocServer32          : $((Get-ItemProperty ("Registry::HKEY_CLASSES_ROOT\CLSID\$clsid\InprocServer32")).'(default)')"
}
"程序目录                : $(Yes (Test-Path $progDir))"
foreach($n in @('wenshu.dll','wenshux64.dll','WenshuServer.exe','WenshuDeployer.exe','WenshuSetup.exe','rime.dll')){
  $p = Join-Path $progDir $n
  "  $n : $(if(Test-Path $p){(Get-Item $p).Length}else{'缺失'})"
}
"用户目录                : $userDir ($(Yes (Test-Path $userDir)))"
"GPT-2 模型              : $(if(Test-Path (Join-Path $userDir 'nova_lm\gpt2.gguf')){(Get-Item (Join-Path $userDir 'nova_lm\gpt2.gguf')).Length}else{'缺失'})"
"编译后 schema           : $(if(Test-Path (Join-Path $userDir 'build\rime_ice.schema.yaml')){'存在'}else{'缺失'})"
if(Test-Path (Join-Path $userDir 'build\rime_ice.schema.yaml')){
  "nova_lm_filter 已启用   : $(Yes ([bool](Select-String -Path (Join-Path $userDir 'build\rime_ice.schema.yaml') -Pattern 'nova_lm_filter' -SimpleMatch -Quiet)))"
}
"WenshuServer 进程       : $(Yes ([bool](Get-Process -Name WenshuServer -ErrorAction SilentlyContinue)))"
"== 结束 =="