import AppKit

// Entry point. Runs as a background agent (no Dock icon); see Info.plist LSUIElement.
let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
