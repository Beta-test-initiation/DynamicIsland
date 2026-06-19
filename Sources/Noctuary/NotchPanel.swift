import AppKit
import SwiftUI

// A borderless, non-activating panel that can still become key (so the text field
// accepts typing) without bringing the whole app forward and stealing focus.
final class FloatingPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}

final class NotchController {
    let panel: FloatingPanel
    private let state: AppState
    private let hosting: NSHostingView<IslandView>

    private let openSize = CGSize(width: 640, height: 432)

    init(state: AppState) {
        self.state = state

        // Measure the notch BEFORE building the view, so the idle pill can hug it exactly.
        let screen = NSScreen.screens.first(where: { $0.safeAreaInsets.top > 1 }) ?? NSScreen.main
        let inset = screen?.safeAreaInsets.top ?? 24
        state.topInset = max(inset, 22)
        if let s = screen {
            let left = s.auxiliaryTopLeftArea?.width ?? 0
            let right = s.auxiliaryTopRightArea?.width ?? 0
            let nw = s.frame.width - left - right
            state.notchWidth = (nw > 60 && nw < 420) ? nw : 200
        }

        hosting = NSHostingView(rootView: IslandView(state: state))

        panel = FloatingPanel(
            contentRect: NSRect(origin: .zero, size: openSize),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered, defer: false)
        panel.isFloatingPanel = true
        panel.level = .statusBar
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.hasShadow = false           // the SwiftUI card draws its own shadow
        panel.hidesOnDeactivate = false
        panel.isMovableByWindowBackground = false

        hosting.autoresizingMask = [.width, .height]
        panel.contentView = hosting

        state.onPhaseChange = { [weak self] phase in self?.apply(phase) }

        setSize(open: false)
        panel.ignoresMouseEvents = true   // idle never blocks the menu bar
        panel.orderFrontRegardless()
    }

    /// The built-in (notched) display if present, else the screen under the cursor, else main.
    private func targetScreen() -> NSScreen? {
        if let notched = NSScreen.screens.first(where: { $0.safeAreaInsets.top > 1 }) { return notched }
        return NSScreen.screens.first(where: { $0.frame.contains(NSEvent.mouseLocation) }) ?? NSScreen.main
    }

    private func setSize(open: Bool) {
        guard let screen = targetScreen() else { return }
        if open {
            // Drop the card down so its content clears the menu bar / notch.
            let topInset = max(screen.safeAreaInsets.top, 22)
            let topAnchor = screen.frame.maxY - topInset
            let x = screen.frame.midX - openSize.width / 2
            let y = topAnchor - openSize.height
            panel.setFrame(NSRect(x: x, y: y, width: openSize.width, height: openSize.height), display: true)
        } else {
            // Idle: sit entirely within the notch band, flush to the very top — no wallpaper footprint.
            let w = state.notchWidth
            let h = state.topInset
            let x = screen.frame.midX - w / 2
            let y = screen.frame.maxY - h
            panel.setFrame(NSRect(x: x, y: y, width: w, height: h), display: true)
        }
    }

    private func apply(_ phase: Phase) {
        switch phase {
        case .idle:
            // Let the SwiftUI card spring closed first, then shrink up into the notch band.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.55) { [weak self] in
                guard let self, self.state.phase == .idle else { return }
                self.setSize(open: false)
                self.panel.ignoresMouseEvents = true
            }
        case .writing, .todos:
            setSize(open: true)
            panel.ignoresMouseEvents = false
            panel.makeKeyAndOrderFront(nil)               // allow typing without activating the app
        case .nudge, .sealed:
            setSize(open: true)
            panel.ignoresMouseEvents = false
            panel.orderFrontRegardless()                  // appear without stealing key focus
        }
    }
}
