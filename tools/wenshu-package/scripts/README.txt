文枢输入法（Wenshu IME）独立版 1.0.0
====================================

基于 Weasel/Rime 改造的独立 TSF 输入法，内置 GPT-2 整句重排模型。
不依赖、不覆盖系统已有的「小狼毫 / Weasel」输入法。

安装
----
1. 解压本压缩包到任意目录。
2. 右键「安装文枢输入法.bat」→ 以管理员身份运行（双击会自动请求提权）。
3. 安装完成后，到 Windows 设置 → 时间和语言 → 语言 → 中文(简体) → 键盘 → 添加键盘，选择「文枢」。
4. 若候选面板没有立即出现，注销并重新登录 Windows。

目录
----
- 程序: %ProgramFiles%\Wenshu
- 用户数据与词典: %APPDATA%\Wenshu
- GPT-2 模型: %APPDATA%\Wenshu\nova_lm\gpt2.gguf

卸载
----
以管理员身份运行 %ProgramFiles%\Wenshu\uninstall.ps1（或在解压目录运行 uninstall.ps1）。
卸载会保留 %APPDATA%\Wenshu 中的用户词典与设置。

已知限制
----
- 仅提供 TSF 输入法，不安装旧版 IME 键盘。
- 语音输入的云端 API Key 已在包中清空，请在 %APPDATA%\Wenshu\voice-settings.txt 中自行填写。
- 首次部署会编译 Rime 配置并加载约 111 MB 的 GPT-2 模型，可能需要 1-2 分钟。
