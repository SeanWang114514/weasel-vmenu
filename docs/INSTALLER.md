# 安装包（改版小狼毫 / Weasel vmenu）

本仓库的 `fix/weasel-grid-9x4` 分支是小狼毫（Weasel）的**改版源码**：
候选栏 9×4 网格、v 菜单（符号面板 / 剪贴板 / 收藏 / 快捷输入）、符号面板两层键盘导航等。

## 一、直接安装

从 Releases 下载 `weasel-<version>-vmenu-installer.exe`，双击安装即可。安装包用 NSIS 打包，包含：

- `WeaselServer.exe`、`WeaselDeployer.exe`、`WeaselSetup.exe`（x64）
- `weasel.dll` / `weasel.ime`（x86 TSF/IME）、`weaselx64.dll` / `weaselx64.ime`（x64）
- `rime.dll`（librime）与 `data\`（luna_pinyin 等默认方案、opencc、preview 图）
- 开始菜单快捷方式、卸载程序、开机自启项

安装时会调 `WeaselSetup.exe /i` 注册输入法与 TSF，结束后自动部署。

> 安装前会提示卸载旧版小狼毫；用户词典目录 `%APPDATA%\Rime` 不受影响。

## 二、从源码构建安装包

```bat
:: 1) 编译（VS 2022/2026 + Boost 1.84，见 INSTALL.md）
build.bat weasel

:: 2) 打包（需要 NSIS 3.x）
powershell -ExecutionPolicy Bypass -File tools\build-installer.ps1 -Version 0.17.4 -Build 48
```

产物：`dist\weasel-0.17.4.48-vmenu-installer.exe`，脚本同时打印 SHA256。

脚本做的事：

1. 把 `output\` 复制到 `build\pkg\weasel`，剔除 `*.pdb/*.exp/*.lib`；
2. 把 `resource\weasel.ico` 放到 `build\pkg\resource`（`install.nsi` 里是 `..\resource`）；
3. 用 `/DPRODUCT_VERSION /DWEASEL_VERSION /DWEASEL_BUILD` 调 `makensis install.nsi`；
4. 输出到 `archives\` 并复制到 `dist\`，打印 SHA256。

## 三、静默安装

```bat
weasel-0.17.4.48-vmenu-installer.exe /S
```

静默模式下不会询问「自动检查更新」，并直接执行 `WeaselDeployer.exe /deploy`。

## 四、已知构建坑

- `WeaselTSF` 与 `WeaselIME` 都会写 `output\weasel.exp`，并行构建会 `LNK1104`；用 `/m:1` 串行构建。
- `output\weasel.dll` 被已安装的输入法加载（explorer/chrome 等进程）时无法覆盖；构建前先 `WeaselServer.exe /q` 或用新输出目录。
- 重编 `rime.dll` 时若漏掉 librime-lua 插件，v 菜单会静默失效（候选栏正常但 `v` 无反应）。
