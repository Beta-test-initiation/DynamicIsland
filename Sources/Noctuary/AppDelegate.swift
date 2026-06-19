import AppKit
import ServiceManagement

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var state: AppState!
    private var notch: NotchController!
    private var scheduler: Scheduler!
    private var statusItem: NSStatusItem!
    private var contextMenu: NSMenu!
    private var escMonitor: Any?

    func applicationDidFinishLaunching(_ notification: Notification) {
        state = AppState()
        notch = NotchController(state: state)
        scheduler = Scheduler(state: state)
        scheduler.start()
        setupStatusItem()

        // Esc closes the island when it's open (and the panel is key).
        escMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            if event.keyCode == 53, let s = self?.state, s.phase != .idle {
                s.dismiss()
                return nil
            }
            return event
        }

        // Preview hook (used only for screenshot verification): NOCTUARY_PREVIEW=nudge|writing
        if let preview = ProcessInfo.processInfo.environment["NOCTUARY_PREVIEW"] {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
                switch preview {
                case "writing": self?.state.captureNow()
                case "todos":   self?.state.openTodos()
                default:        self?.state.openNudge()
                }
            }
        }
    }

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem.button {
            button.title = "❦"                                    // aldus leaf — a quiet neoclassical mark
            button.font = NSFont(name: "Hoefler Text", size: 15) ?? button.font
            button.toolTip = Features.dailyTodos ? "Noctuary — click for to-dos, right-click for menu" : "Noctuary"
        }

        contextMenu = buildMenu()
        if Features.dailyTodos {
            // Left-click opens the to-do card; right-click (or ⌃-click) shows the menu.
            statusItem.button?.action = #selector(statusClicked)
            statusItem.button?.target = self
            statusItem.button?.sendAction(on: [.leftMouseUp, .rightMouseUp])
        } else {
            statusItem.menu = contextMenu
        }
    }

    @objc private func statusClicked() {
        let event = NSApp.currentEvent
        let rightish = event?.type == .rightMouseUp || (event?.modifierFlags.contains(.control) ?? false)
        if rightish {
            statusItem.menu = contextMenu
            statusItem.button?.performClick(nil)   // present the menu
            statusItem.menu = nil                  // restore left-click behaviour
        } else {
            state.toggleTodos()
        }
    }

    private func buildMenu() -> NSMenu {
        let menu = NSMenu()
        if Features.dailyTodos {
            add(menu, "Today's to-dos", #selector(openTodos), key: "t")
        }
        add(menu, "Write an idea now", #selector(captureNow), key: "n")
        menu.addItem(.separator())

        let groundItem = NSMenuItem(title: "Ground", action: nil, keyEquivalent: "")
        let groundMenu = NSMenu()
        for g in Ground.allCases {
            let item = NSMenuItem(title: g.rawValue.capitalized, action: #selector(setGround(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = g.rawValue
            item.state = (state.ground == g) ? .on : .off
            groundMenu.addItem(item)
        }
        groundItem.submenu = groundMenu
        menu.addItem(groundItem)

        menu.addItem(.separator())
        add(menu, "Reveal vault in Finder", #selector(reveal))
        add(menu, "Choose vault folder…", #selector(choose))

        let login = NSMenuItem(title: "Open at login", action: #selector(toggleLogin(_:)), keyEquivalent: "")
        login.target = self
        login.state = (SMAppService.mainApp.status == .enabled) ? .on : .off
        menu.addItem(login)

        menu.addItem(.separator())
        menu.addItem(withTitle: "Quit Noctuary", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        return menu
    }

    private func add(_ menu: NSMenu, _ title: String, _ action: Selector, key: String = "") {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.target = self
        menu.addItem(item)
    }

    @objc private func openTodos() { state.openTodos() }
    @objc private func captureNow() { state.captureNow() }
    @objc private func reveal() { state.store.revealVault() }
    @objc private func choose() { state.store.chooseVault() }

    @objc private func setGround(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String, let g = Ground(rawValue: raw) else { return }
        state.setGround(g)
        sender.menu?.items.forEach { $0.state = ($0 === sender) ? .on : .off }
    }

    @objc private func toggleLogin(_ item: NSMenuItem) {
        do {
            if SMAppService.mainApp.status == .enabled {
                try SMAppService.mainApp.unregister()
                item.state = .off
            } else {
                try SMAppService.mainApp.register()
                item.state = .on
            }
        } catch {
            NSSound.beep()
        }
    }
}
