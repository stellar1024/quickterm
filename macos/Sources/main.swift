import AppKit

// QuickTerm 入口：启动后由 AppDelegate 接管。
let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.regular)
app.run()
