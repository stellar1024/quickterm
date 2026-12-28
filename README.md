<p align="center">
  <img src="assets/logo.png" width="144" alt="QuickTerm logo" />
</p>

<h1 align="center">QuickTerm</h1>

<p align="center">
  <strong>在 Finder 里点一下，终端就在当前文件夹打开。</strong><br/>
  支持 macOS 与 Windows 的原生小工具：不废话、不刷屏，终端里只留下目录路径。
</p>

<p align="center">
  <a href="https://github.com/stellar1024/quickterm/releases"><img src="https://img.shields.io/github/v/release/stellar1024/quickterm?style=flat-square&color=2DD4BF" alt="Release"></a>
  <a href="https://github.com/stellar1024/quickterm/actions/workflows/release.yml"><img src="https://img.shields.io/github/actions/workflow/status/stellar1024/quickterm/release.yml?style=flat-square&label=build" alt="Build"></a>
  <img src="https://img.shields.io/badge/platform-macOS%2012%2B%20%7C%20Windows%2010%2B-0B1220?style=flat-square" alt="Platform">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT--NC-2DD4BF?style=flat-square" alt="License"></a>
</p>

---

## 为什么是 QuickTerm

平时想在某个目录里敲命令，通常要打开终端、`cd` 一大串路径——运气不好还先 `ls` 一下确认有没有走错。QuickTerm 把这一串动作压缩成一步（以 macOS 为例）：

1. 把 QuickTerm 从「应用程序」拖到 Finder 工具栏
2. 在 Finder 里进入任意文件夹，点一下工具栏上的 QuickTerm
3. 终端窗口出现，**当前目录就是它**，屏幕上只有一行高亮的目录路径 + 你自己的 shell 提示符

Windows 上则是启动 QuickTerm 后选择（或拖入）文件夹，效果相同。

没有 `cd` 命令记录，没有执行日志，没有「Last login」残留——启动脚本会清屏并清除回滚缓冲区，然后自删除。

## 功能特性

- **一步直达**：macOS 把图标拖到 Finder 工具栏，点一下就在当前文件夹打开终端；Windows 选择文件夹即可。
- **干净终端**：清屏 + 清除回滚记录，只打印目录路径，不留下任何操作命令。
- **原生双端**：
  - macOS：Swift + AppKit，通用二进制（Apple Silicon / Intel），`.app` / `.dmg` / `.zip`
  - Windows：C# + WinForms，单文件 exe，`.exe` 安装包 / 便携 zip
- **多种打开方式**：
  - macOS：点 Finder 工具栏上的 QuickTerm，直接打开当前访达窗口所在的文件夹
  - macOS：把文件夹拖到 App 图标，或命令行 `open -a QuickTerm /path`
  - Windows：启动后选择 / 拖入文件夹，或安装时勾选右键菜单「用 QuickTerm 在终端中打开」
  - 命令行直开：`QuickTerm.exe "D:\Projects"` / `open -a QuickTerm /path`
- **终端自动适配**：Windows 优先 Windows Terminal，其次 PowerShell，最后 cmd；macOS 默认系统 Terminal（可切换 iTerm2）。
- **安装方式齐全**：桌面安装包（DMG / setup.exe）、脚本安装、便携版、源码构建。
- **自动化打包**：两端均有一键打包脚本；GitHub Actions 打 tag 即产出 Release 产物。
- **零依赖、无遥测**：不联网、不收集数据、不常驻后台。

## 安装

> 安装包由 GitHub Actions 在推送 tag 时自动构建并发布到 [Releases](https://github.com/stellar1024/quickterm/releases)。

### 方式一：桌面软件安装（推荐）

**macOS**

1. 从 [Releases](https://github.com/stellar1024/quickterm/releases/latest) 下载 `QuickTerm-<version>-macOS-universal.dmg`
2. 双击打开 DMG，在窗口里把左侧的 **QuickTerm** 拖到右侧的 **Applications** 文件夹（窗口顶部有箭头提示）
3. 等复制结束，在「启动台」或 Finder 边栏中点一下 ⏏ 退出这个安装盘
4. 打开「应用程序」（快捷键 `⌘⇧A`），即可看到 **QuickTerm**
5. 首次打开若被 Gatekeeper 拦截：右键图标 →「打开」；或执行：

```bash
xattr -dr com.apple.quarantine /Applications/QuickTerm.app
```

> **推荐用法：把 QuickTerm 固定到 Finder 工具栏**
>
> 1. 打开「应用程序」（`⌘⇧A`），找到 **QuickTerm**（它是后台小工具，不占 Dock，启动台里可能搜不到，但一定在「应用程序」文件夹里）
> 2. 把这个图标拖到任意 Finder 窗口顶部的工具栏上，松手后工具栏就会多出一个 QuickTerm 按钮（按住 `⌘` 拖动可以调整位置）
> 3. 在 Finder 里进入任意文件夹，点一下工具栏上的 QuickTerm：终端直接在该文件夹打开，**不会弹出选择框**
> 4. 首次点击时系统会询问是否允许 QuickTerm 控制「访达」，请点「好」（之后可在「系统设置 → 隐私与安全性 → 自动化」里修改）
>
> 在「应用程序」里双击 QuickTerm 也一样：它会打开最前面的访达窗口所在目录；只有访达里一个窗口都没有时，才会弹出文件夹选择框。

**Windows**

1. 从 Releases 下载 `QuickTerm-<version>-windows-x64-setup.exe`
2. 双击安装（无需管理员权限，默认装到 `%LOCALAPPDATA%\Programs\QuickTerm`）
3. 安装向导中可勾选：
   - 创建桌面快捷方式
   - **添加右键菜单：用 QuickTerm 在终端中打开**（在文件夹图标或空白处右键）

便携版 `QuickTerm-<version>-windows-x64-portable.zip` 解压后直接运行 `QuickTerm.exe` 即可。

### 方式二：脚本安装

**macOS**（下载最新 Release，自动放入「应用程序」并移除隔离属性，安装后会在 Finder 中定位到 App）：

```bash
curl -fsSL https://raw.githubusercontent.com/stellar1024/quickterm/main/scripts/install-macos.sh | bash
```

指定版本或安装目录：

```bash
QUICKTERM_VERSION=1.0.0 QUICKTERM_APP_DIR=~/Applications \
  bash scripts/install-macos.sh
```

使用本地构建产物（需先执行 `./macos/build_macos.sh`）：

```bash
bash scripts/install-macos.sh --local
```

**Windows**（PowerShell）：

```powershell
irm https://raw.githubusercontent.com/stellar1024/quickterm/main/scripts/install-windows.ps1 -OutFile install-windows.ps1
powershell -ExecutionPolicy Bypass -File .\install-windows.ps1
```

带右键菜单（并跳过桌面快捷方式）：

```powershell
powershell -ExecutionPolicy Bypass -File .\install-windows.ps1 -ContextMenu -NoDesktopShortcut
```

脚本安装会自动创建开始菜单快捷方式，并写入系统「应用和功能」的卸载项。

## 使用

### 图形界面

| 操作 | 效果 |
| --- | --- |
| macOS：点 Finder 工具栏上的 QuickTerm | 直接在当前文件夹打开终端，不弹选择框 |
| macOS：双击「应用程序」里的 QuickTerm | 打开最前面的访达窗口所在目录 |
| macOS：访达里没有任何窗口 | 弹出文件夹选择框（兜底） |
| Windows：启动 QuickTerm | 弹出文件夹选择框；选中后终端打开到该目录 |
| 把文件夹拖到 App 图标 | 直接打开；Windows 也可把文件夹拖进窗口 |
| 右键文件夹（Windows，需安装时勾选） | 「用 QuickTerm 在终端中打开」 |
| 取消选择 | 程序退出，不驻留 |

### 命令行

```bash
# macOS
open -a QuickTerm /Users/me/Projects
open -a QuickTerm .            # 当前目录

# Windows
QuickTerm.exe "D:\Projects\my-app"
QuickTerm.exe "%CD%"
```

命令行传入有效目录时会跳过界面直接打开终端，适合配合快捷键工具、任务栏固定项或脚本使用。

### 终端里的样子

macOS 打开后的窗口大致如下（清屏后先显示路径，再显示你自己的提示符）：

```text
/Users/me/Projects/quickterm
%
```

Windows Terminal 打开后直接是目标目录的提示符（提示符本身会带上路径）：

```text
PS D:\Projects\quickterm>
```

### 可选：默认使用 iTerm2（macOS）

```bash
defaults write io.github.stellar1024.quickterm terminal -string iterm   # 启用
defaults delete io.github.stellar1024.quickterm terminal                # 恢复 Terminal
```

直接启动可执行文件时也可用环境变量 `QUICKTERM_TERMINAL=iterm` 覆盖此设置。

## 工作原理

### macOS

1. 应用以 `LSUIElement` 后台方式启动（不占 Dock）。确定打开哪个目录，按以下优先级：
   - `open` 事件传入的目录（把文件夹拖到 App 图标、`open -a QuickTerm /path`）
   - 用 AppleScript 询问访达：取最前窗口正在显示的目录；窗口停在「最近使用」「AirDrop」等没有真实路径的视图时，再取选中的项目（文件则取其所在目录）
   - 访达没有任何窗口时，才弹出 `NSOpenPanel`
2. 在 `~/Library/Caches/QuickTerm/` 生成一次性启动脚本 `open-<uuid>.command`，内容为：

   ```zsh
   #!/bin/zsh -l
   cd -- '<目标目录>' || exit 1
   /bin/rm -f -- "$0" 2>/dev/null
   printf '\033[H\033[2J\033[3J'          # 清屏 + 清除回滚缓冲
   printf '\033[1;36m%s\033[0m\n' "$PWD"  # 只打印目录路径
   exec '<用户 shell>' -l -i
   ```

3. 用系统 Terminal 打开该脚本（`open -a Terminal ...`）。脚本执行后自删除，所以终端里看不到任何命令回显。
4. 若终端未如期打开，回退为 `open -a Terminal <目录>`。

### Windows

1. WinForms 启动后弹出 `FolderBrowserDialog`（或接收拖入的目录）。
2. 按优先级尝试：

   | 顺序 | 终端 | 行为 |
   | --- | --- | --- |
   | 1 | Windows Terminal (`wt.exe`) | `wt -w new new-tab --startingDirectory <dir>` |
   | 2 | Windows PowerShell | `Set-Location` → `Clear-Host` → 输出目录路径 |
   | 3 | cmd.exe | `cd /d <dir>` → `cls` → 输出目录路径 |

所有方式都不会回显执行的命令；PowerShell / cmd 会额外 `Clear-Host` / `cls` 清屏后再显示路径。

## 打包与构建

两边都提供了独立、可重复的自动化打包脚本，执行后产物位于 `dist/`。

### macOS

环境要求：macOS 12+、Xcode Command Line Tools（提供 `swiftc`、`sips`、`iconutil`、`hdiutil`）。

```bash
chmod +x macos/build_macos.sh
./macos/build_macos.sh 1.0.0          # 版本号可省略，默认 1.0.0
```

产物：

```text
dist/macos/
├── QuickTerm-1.0.0-macOS-universal.dmg
└── QuickTerm-1.0.0-macOS-universal.zip
```

说明：

- 默认构建 `arm64 + x86_64` 通用二进制；只构建本机架构可用 `ARCHS="$(uname -m)" ./macos/build_macos.sh`
- 自动从 `assets/logo.png` 生成 `AppIcon.icns`
- 自动做 ad-hoc 签名（未使用 Developer ID 公证，首次打开需右键→打开或移除隔离属性）
- DMG 内含 `Applications` 快捷方式，拖入即可安装

### Windows

环境要求：Windows 10/11、[.NET 8 SDK](https://dotnet.microsoft.com/download)、[NSIS 3](https://nsis.sourceforge.io/)（`winget install NSIS.NSIS` 或 `choco install nsis -y`）。

```powershell
.\windows\build_windows.ps1 -Version 1.0.0
# 仅生成便携版：
.\windows\build_windows.ps1 -Version 1.0.0 -SkipInstaller
```

产物：

```text
dist\windows\
├── QuickTerm-1.0.0-windows-x64-setup.exe      # NSIS 安装包
└── QuickTerm-1.0.0-windows-x64-portable.zip   # 便携版
```

说明：

- `dotnet publish` 生成 win-x64 自包含单文件 exe（目标机器无需安装 .NET）
- NSIS 脚本为 `windows/installer/QuickTerm.nsi`，支持简体中文向导、可选右键菜单、开始菜单/桌面快捷方式、标准卸载
- 安装包是 per-user 安装，不需要管理员权限
- 项目开启了 `EnableWindowsTargeting`，也可以用 `dotnet publish` 在 Linux/macOS 上交叉编译单文件 exe；NSIS 安装包需在 Windows（或装有 makensis 的环境）生成

### 发布新版本（GitHub Actions）

`.github/workflows/release.yml` 会在两种情况下运行：

1. 推送形如 `v1.0.0` 的 tag：

   ```bash
   git tag v1.0.0
   git push origin v1.0.0
   ```

2. 在 Actions 页面手动触发 `Build & Release`，填写版本号。

CI 分别在 `macos-latest` 和 `windows-latest` 上执行上述打包脚本，并将 4 个产物合并上传到该版本的 GitHub Release。也可以只构建、不发 Release（手动触发时把 `release` 设为 `false`）。

## 项目结构

```text
quickterm/
├── assets/
│   ├── logo.svg              # 图标矢量母版
│   ├── logo.png              # 1024px 导出
│   ├── logo-256.png          # 应用内使用
│   └── app.ico               # Windows 图标（多尺寸）
├── macos/
│   ├── Sources/
│   │   ├── main.swift        # 入口
│   │   └── AppDelegate.swift # 选择目录、生成启动脚本、打开终端
│   ├── Info.plist            # Bundle 配置（含文件夹文档类型）
│   └── build_macos.sh        # macOS 打包脚本
├── windows/
│   ├── QuickTerm/
│   │   ├── Program.cs        # 入口（支持命令行直开）
│   │   ├── MainForm.cs       # 主窗口（选择/拖拽/异步打开）
│   │   ├── RoundedButton.cs  # 自绘圆角按钮
│   │   ├── TerminalLauncher.cs # WT → PowerShell → cmd 回退
│   │   ├── QuickTerm.csproj
│   │   └── app.manifest
│   ├── installer/
│   │   └── QuickTerm.nsi     # NSIS 安装包脚本
│   └── build_windows.ps1     # Windows 打包脚本
├── scripts/
│   ├── install-macos.sh      # macOS 脚本安装
│   └── install-windows.ps1   # Windows 脚本安装
├── .github/workflows/
│   └── release.yml           # CI 构建与发布
├── LICENSE                   # MIT-NC
└── README.md
```

## 常见问题

**Q：macOS 提示「无法打开，因为无法验证开发者」或「已损坏」？**
项目没有 Apple Developer ID 签名与公证，属于正常现象。右键 App →「打开」，或执行 `xattr -dr com.apple.quarantine /Applications/QuickTerm.app`。

**Q：装完在「应用程序」里找不到 QuickTerm？**
先确认 DMG 里是真的把图标拖进了右侧的 Applications 文件夹（只打开 App 并不算安装）。QuickTerm 是后台小工具，不显示在 Dock 和启动台里，但会出现在「应用程序」文件夹中。装好后可以用下面的命令核对：

```bash
ls -ld /Applications/QuickTerm.app
mdfind "kMDItemCFBundleIdentifier == 'io.github.stellar1024.quickterm'"
```

如果文件存在但 Finder 没刷新，重启一下 Finder（`killall Finder`）或启动台（`killall Dock`）。也可以直接用脚本安装，它会自动复制到「应用程序」、注册到系统并在 Finder 里定位到你：

```bash
bash scripts/install-macos.sh
```

**Q：拖不进 Finder 工具栏？**
请先把 App 安装到「应用程序」，再从那里把 QuickTerm 图标拖到 Finder 窗口顶部工具栏；直接从 DMG 安装盘里拖会失败（那只是只读的临时卷，卸载后快捷方式就失效了）。如果拖上去后点不动，检查系统设置里是否允许了「自动化 → QuickTerm → 访达」。

**Q：点击 QuickTerm 时提示「QuickTerm 想要控制访达」？**
这是 macOS 的「自动化」权限，QuickTerm 需要通过它读取访达当前窗口的文件夹路径。点「好」即可，之后不会再问。
如果误点了「不允许」，可以到「系统设置 → 隐私与安全性 → 自动化」里找到 QuickTerm，勾选「访达」。
（由于应用只做了 ad-hoc 签名，每次大版本更新后系统可能会重新询问一次，属正常现象。）

**Q：点击 QuickTerm 打开了错误的目录？**
QuickTerm 打开的是最前面的访达窗口正在显示的目录，和你在 Finder 里看到的路径一致。如果窗口停在「最近使用」「AirDrop」或搜索结果，访达没有真实目录可读，此时会退回使用选中的项目，仍然取不到就弹出文件夹选择框。

**Q：终端里为什么还会看到提示符，而不是只有路径？**
路径是 QuickTerm 打印的；提示符来自你自己的 shell（`.zshrc` / PowerShell profile），属于正常交互环境。QuickTerm 保证不留下自己执行的任何命令记录。

**Q：Windows 上为什么打开的是 PowerShell 而不是 Windows Terminal？**
只有检测到 `wt.exe`（Windows 11 自带，或从 Microsoft Store 安装）时才会使用 Windows Terminal。否则自动回退到 PowerShell，功能一致。

**Q：能换成 iTerm2 / 其他终端吗？**
macOS 目前支持系统 Terminal 和 iTerm2（见上文 `defaults write`）。Windows 暂固定为 WT → PowerShell → cmd 自动回退，可在 `TerminalLauncher.cs` 中扩展。

**Q：Windows 脚本提示禁止运行脚本？**
用 `powershell -ExecutionPolicy Bypass -File .\install-windows.ps1` 执行，不影响系统全局策略。

**Q：如何卸载？**
- macOS：把「应用程序」中的 QuickTerm 拖到废纸篓即可；缓存目录 `~/Library/Caches/QuickTerm` 可一并删除。
- Windows：安装包版本在「设置 → 应用 → 已安装的应用」中卸载；脚本安装版本同样会出现在该列表中，也可直接运行安装目录下的 `uninstall.ps1`。

**Q：是否收集数据、是否联网？**
不收集、不联网、无更新检查、无后台进程。唯一会访问网络的是安装脚本下载 Release 文件。

## 许可协议（MIT-NC）

本项目采用 **MIT Non-Commercial License（MIT-NC）**：在 MIT 协议的基础上附加非商业使用限制。

- ✅ 个人使用、学习、教学、科研及其他非商业用途：可自由使用、复制、修改、分发
- ✅ 修改或分发时需保留版权声明与本协议文本
- ❌ 商业用途（包括企业内部使用、集成进商业产品、作为付费服务的一部分）：需事先取得版权人的书面许可
- ⚠️ 软件按「原样」提供，不附带任何明示或暗示担保

完整条款见 [LICENSE](LICENSE)。如需商业授权，请通过 GitHub Issue 联系作者。

---

<p align="center"><sub>Made with care by <a href="https://github.com/stellar1024">stellar1024</a> · QuickTerm</sub></p>
