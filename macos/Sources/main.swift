import AppKit

// QuickTerm 入口：后台小工具（不占 Dock），启动后由 AppDelegate 接管。
let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
