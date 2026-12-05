# 文枢输入法（Wenshu IME）

独立 TSF 输入法，基于 Weasel/Rime fork，内置 GPT-2 整句重排模型。
与原版小狼毫共存：不覆盖系统 `weasel.dll`，使用独立 CLSID、注册表根、进程名和数据目录。

## 身份标识

| 项 | 值 |
|---|---|
| TSF CLSID | `{5FF6AD10-5FCD-4B90-9B5F-F4FF59DCB59E}` |
| Profile GUID | `{F57D0ADD-4DEC-4AAA-8566-B9ED0DADDE14}` |
| LangBar GUID | `{E0C60F4C-30D0-497C-B5D1-66DF694E797C}` |
| DisplayAttribute GUID | `{2F4C13AD-F1B1-406C-A640-95B581C2C2BC}` |
| HKLM/HKCU 根 | `Software\Wenshu\IME` |
| Rime 根 | `Software\Wenshu` |
| 用户数据 | `%APPDATA%\Wenshu` |
| 程序目录 | `%ProgramFiles%\Wenshu` |
| IPC | `WenshuIPCWindow_1.0` / `WenshuNamedPipe` |
| Rime app / log | `rime.wenshu` / `%TEMP%\rime.wenshu` |

## 二进制

`wenshu.dll`（x86）、`wenshux64.dll`（x64）、`WenshuServer.exe`、`WenshuDeployer.exe`、`WenshuSetup.exe`、私有 `rime.dll`（静态含 GPT-2/ggml/Lua/OpenCC）。
TSF DLL 注册到安装目录，不复制到 System32，避免与现役 Weasel 互相覆盖。

## 构建

分支 `wenshu-standalone` 推送后触发 `.github/workflows/build-weasel.yml`（name `build-wenshu-ime`），发布 `wenshu-ime-binaries.zip`。
本机无 MSVC/ATL，编译在 GitHub Actions 完成。仓库自带 vc143 Boost 静态库与 librime import lib，CI 跳过这两项最耗时的编译，只编 Weasel 可执行文件。
`rime.dll` 使用已验证的本地构建（`D:\VibeCoding\nova-rime-build`），不采用 CI 里不带 nova-lm 的 rime.dll。

## 打包与安装

打包脚本见 `tools/wenshu-package/build-package.ps1`，安装脚本见 `tools/wenshu-package/scripts/`。安装包为 zip + 自提权 PowerShell 安装脚本，不依赖 NSIS。

最终包（本地产物，未上传公开仓库）：

| 项 | 值 |
|---|---|
| 文件 | `D:\VibeCoding\wenshu-package\out\WenshuIME-1.0.0.zip` |
| 大小 | 148,891,341 字节（约 142 MiB） |
| SHA-256 | `493002D8088BFAB7CBFE2A0C9DDBB1987CFDF9753762192191C1CC6FD9863940` |
| CI 二进制 | release `wenshu-28` / `wenshu-ime-binaries.zip` |

安装：解压后右键 `安装文枢输入法.bat` → 以管理员身份运行；安装后到 Windows 语言设置中添加「文枢」键盘。首次部署会编译 Rime 配置并加载 111 MB GPT-2 模型。安装包内附 `verify-install.bat`，可运行后把自检输出贴回用于排障。

包内已脱敏：语音 API Key 清空，不含用户词典、日志、备份；Lua 中 Windows 侧 `/Rime/` 路径已改为 `/Wenshu/`（仅保留 ibus 分支的 `/rime/`）。

## 已知限制

- 只注册 TSF，不安装旧版 IME。
- 语音云端 API Key 不随包分发，需用户自行填写。
- 需要管理员权限注册 TSF；当前用户非管理员，真机安装由用户执行。
- 模型与词库来自当前 `%APPDATA%\Rime`，打包时脱敏并清理日志、用户词典、备份。
- 卸载保留 `%APPDATA%\Wenshu`，避免丢失用户词典。

