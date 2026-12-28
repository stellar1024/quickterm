import AppKit

/// QuickTerm 的入口逻辑：
/// 1. 从 Finder 工具栏 / App 图标 / Dock 点击启动时，读取最前访达窗口正在显示的目录；
/// 2. 在该目录打开一个干净的终端；
/// 3. 只有访达里没有任何窗口时，才退回手动选择文件夹。
final class AppDelegate: NSObject, NSApplicationDelegate {

    private var handledLaunch = false

    // MARK: - 生命周期

    func applicationDidFinishLaunching(_ notification: Notification) {
        buildMainMenu()

        // 通过拖拽文件夹到图标 / `open -a QuickTerm <dir>` 启动时，
        // application(_:open:) 会先到达，稍等片刻再判断。
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) { [weak self] in
            guard let self = self, !self.handledLaunch else { return }
            self.openFromFinder()
        }
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        guard let url = urls.first, !handledLaunch else { return }
        handledLaunch = true
        let directory = directoryURL(for: url)
        if !openTerminal(at: directory) {
            // 打开失败时保留界面，让用户重新选择
            chooseFolder()
        }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        return true
    }

    // MARK: - 菜单

    private func buildMainMenu() {
        let mainMenu = NSMenu()

        let appItem = NSMenuItem()
        let appMenu = NSMenu()
        appMenu.addItem(withTitle: "关于 QuickTerm",
                        action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)),
                        keyEquivalent: "")
        appMenu.addItem(NSMenuItem.separator())
        appMenu.addItem(withTitle: "隐藏 QuickTerm", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        appMenu.addItem(withTitle: "退出 QuickTerm", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appItem.submenu = appMenu
        mainMenu.addItem(appItem)

        let fileItem = NSMenuItem()
        let fileMenu = NSMenu(title: "文件")
        let openItem = NSMenuItem(title: "选择文件夹…", action: #selector(chooseFolder), keyEquivalent: "o")
        openItem.target = self
        fileMenu.addItem(openItem)
        fileItem.submenu = fileMenu
        mainMenu.addItem(fileItem)

        NSApp.mainMenu = mainMenu
    }

    // MARK: - 读取访达当前目录

    private enum FinderResult {
        case directory(String)
        case noWindow
        case denied
        case failed(String)
    }

    private func openFromFinder() {
        guard !handledLaunch else { return }

        switch queryFinder() {
        case .directory(let path):
            handledLaunch = true
            let directory = directoryURL(for: URL(fileURLWithPath: path))
            if !openTerminal(at: directory) {
                chooseFolder()
            }
        case .noWindow:
            // 访达里没有打开的窗口，无法判断“当前文件夹”，这时才退回手动选择
            handledLaunch = true
            chooseFolder()
        case .denied:
            handledLaunch = true
            showAutomationGuide()
        case .failed(let message):
            handledLaunch = true
            showError("无法读取访达当前目录", detail: message)
            NSApp.terminate(nil)
        }
    }

    /// 询问访达：取最前窗口正在显示的目录；
    /// 若窗口停在「最近使用」「AirDrop」等没有真实路径的视图，再退回取选中的项目。
    private func queryFinder() -> FinderResult {
        let source = """
        tell application "Finder"
            if (count of Finder windows) is 0 then return "__QT_NO_WINDOW__"
            set targetPath to ""
            try
                set frontTarget to (get target of window 1) as alias
                set targetPath to POSIX path of frontTarget
            on error
                set targetPath to ""
            end try
            if targetPath is not "" then return targetPath
            set sel to selection
            if (count of sel) > 0 then
                set selPath to ""
                try
                    set chosen to (get item 1 of sel) as alias
                    set selPath to POSIX path of chosen
                on error
                    set selPath to ""
                end try
                if selPath is not "" then return selPath
            end if
            return "__QT_NO_WINDOW__"
        end tell
        """

        guard let script = NSAppleScript(source: source) else {
            return .failed("无法创建 AppleScript。")
        }

        var errorInfo: NSDictionary?
        let result = script.executeAndReturnError(&errorInfo)

        if let errorInfo = errorInfo {
            let code = (errorInfo["NSAppleScriptErrorNumber"] as? Int) ?? 0
            // -1743 / -1744：用户未允许「自动化」访问访达
            if code == -1743 || code == -1744 {
                return .denied
            }
            let message = (errorInfo["NSAppleScriptErrorMessage"] as? String) ?? "AppleScript 错误 \(code)"
            return .failed(message)
        }

        guard let path = result.stringValue, !path.isEmpty, path != "__QT_NO_WINDOW__" else {
            return .noWindow
        }
        return .directory(path)
    }

    /// 把任意 URL 归一化成目录：目录本身保持不变，文件则取它所在的目录。
    private func directoryURL(for url: URL) -> URL {
        let path = url.path
        var isDirectory: ObjCBool = false
        if FileManager.default.fileExists(atPath: path, isDirectory: &isDirectory), isDirectory.boolValue {
            return URL(fileURLWithPath: path, isDirectory: true)
        }
        return url.deletingLastPathComponent()
    }

    // MARK: - 选择目录（兜底）

    @objc func chooseFolder() {
        presentUI()
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.canCreateDirectories = true
        panel.prompt = "在终端中打开"
        panel.message = "选择一个文件夹，QuickTerm 会在终端中直接打开它"
        panel.directoryURL = FileManager.default.homeDirectoryForCurrentUser

        let response = panel.runModal()
        guard response == .OK, let url = panel.url else {
            NSApp.terminate(nil)
            return
        }
        _ = openTerminal(at: url)
    }

    // MARK: - 打开终端

    @discardableResult
    private func openTerminal(at url: URL) -> Bool {
        let path = url.path
        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: path, isDirectory: &isDirectory),
              isDirectory.boolValue else {
            showError("目录不存在", detail: path)
            return false
        }

        let shell = ProcessInfo.processInfo.environment["SHELL"] ?? "/bin/zsh"

        // 主方案：生成一次性启动脚本（.command），由系统 Terminal 打开。
        // 脚本先 cd 到目标目录，清屏并清除回滚记录，只打印目录路径，然后启动交互式 shell。
        // 终端里不会留下 cd、printf 等任何命令记录。脚本运行后会自动删除自身。
        if let scriptURL = writeLaunchScript(path: path, shell: shell) {
            if prefersITerm() {
                if runITerm(command: "cd -- \(shellQuote(path)) && " + cleanupAndPrintSnippet(shell: shell)) {
                    try? FileManager.default.removeItem(at: scriptURL)
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { NSApp.terminate(nil) }
                    return true
                }
            }
            if openWithApplication("Terminal", file: scriptURL) {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { NSApp.terminate(nil) }
                return true
            }
        }

        // 兜底方案：让系统 Terminal 直接以该目录为工作目录新开窗口。
        if openWithApplication("Terminal", file: url) {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { NSApp.terminate(nil) }
            return true
        }

        showError("无法打开终端", detail: "请确认系统已安装「终端」(Terminal.app)。")
        return false
    }

    private func cleanupAndPrintSnippet(shell: String) -> String {
        return "printf '\\033[H\\033[2J\\033[3J' && "
            + "printf '\\033[1;36m%s\\033[0m\\n' \"$PWD\" && "
            + "exec \(shellQuote(shell)) -l -i"
    }

    private func writeLaunchScript(path: String, shell: String) -> URL? {
        let fm = FileManager.default
        let cacheDir = fm.urls(for: .cachesDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("QuickTerm", isDirectory: true)
        do {
            try fm.createDirectory(at: cacheDir, withIntermediateDirectories: true)
            let fileURL = cacheDir.appendingPathComponent("open-\(UUID().uuidString).command")
            // 登录 shell 读取用户的 zprofile（补全 Homebrew 等 PATH），
            // 随后清屏并 exec 交互式 shell（读取 .zshrc / .bashrc）。
            let script = """
            #!/bin/zsh -l
            cd -- \(shellQuote(path)) || exit 1
            /bin/rm -f -- "$0" 2>/dev/null
            printf '\\033[H\\033[2J\\033[3J'
            printf '\\033[1;36m%s\\033[0m\\n' "$PWD"
            exec \(shellQuote(shell)) -l -i
            """
            try script.write(to: fileURL, atomically: true, encoding: .utf8)
            try fm.setAttributes([.posixPermissions: 0o700], ofItemAtPath: fileURL.path)
            return fileURL
        } catch {
            NSLog("QuickTerm: failed to write launch script: \(error)")
            return nil
        }
    }

    private func prefersITerm() -> Bool {
        let env = ProcessInfo.processInfo.environment["QUICKTERM_TERMINAL"]?.lowercased()
        let pref = (env ?? UserDefaults.standard.string(forKey: "terminal") ?? "").lowercased()
        guard pref == "iterm" || pref == "iterm2" else { return false }
        return NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.googlecode.iterm2") != nil
    }

    private func runITerm(command: String) -> Bool {
        let escaped = appleScriptEscape(command)
        let source = """
        tell application "iTerm"
            activate
            set newWindow to (create window with default profile)
            tell current session of newWindow
                write text "\(escaped)"
            end tell
        end tell
        """
        guard let script = NSAppleScript(source: source) else { return false }
        var errorInfo: NSDictionary?
        _ = script.executeAndReturnError(&errorInfo)
        if let errorInfo = errorInfo {
            NSLog("QuickTerm iTerm AppleScript error: \(errorInfo)")
            return false
        }
        return true
    }

    /// 用指定应用打开文件或目录（open -a <app> <path>）。
    private func openWithApplication(_ appName: String, file: URL) -> Bool {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/open")
        process.arguments = ["-a", appName, file.path]
        do {
            try process.run()
            process.waitUntilExit()
            return process.terminationStatus == 0
        } catch {
            NSLog("QuickTerm: open -a \(appName) failed: \(error)")
            return false
        }
    }

    // MARK: - 提示

    /// 切换到前台再显示界面（应用默认是后台工具，不出现在 Dock）。
    private func presentUI() {
        if NSApp.activationPolicy() != .regular {
            NSApp.setActivationPolicy(.regular)
        }
        NSApp.activate(ignoringOtherApps: true)
    }

    private func showError(_ message: String, detail: String) {
        presentUI()
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = message
        alert.informativeText = detail
        alert.addButton(withTitle: "好")
        alert.runModal()
    }

    private func showAutomationGuide() {
        presentUI()
        let alert = NSAlert()
        alert.alertStyle = .informational
        alert.messageText = "需要允许 QuickTerm 读取访达"
        alert.informativeText = "QuickTerm 需要知道访达当前所在的文件夹，才能在这里打开终端。请在「系统设置 → 隐私与安全性 → 自动化」中，找到 QuickTerm 并勾选「访达」，然后回到访达再点一次 QuickTerm 图标。"
        alert.addButton(withTitle: "打开系统设置")
        alert.addButton(withTitle: "取消")
        let response = alert.runModal()
        if response == .alertFirstButtonReturn,
           let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Automation") {
            NSWorkspace.shared.open(url)
        }
        NSApp.terminate(nil)
    }

    // MARK: - 转义工具

    /// 单引号包裹的 shell 参数（POSIX 安全）。
    private func shellQuote(_ value: String) -> String {
        return "'" + value.replacingOccurrences(of: "'", with: "'\\''") + "'"
    }

    /// 转义为 AppleScript 字符串字面量内容。
    private func appleScriptEscape(_ value: String) -> String {
        return value
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
            .replacingOccurrences(of: "\r", with: "\\r")
            .replacingOccurrences(of: "\n", with: "\\n")
    }
}
