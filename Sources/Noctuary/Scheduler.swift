import AppKit

// Fires the summons at 23:00 daily. Survives sleep/wake and missed windows,
// and never triggers twice in one day. Uses block-based timers/observers
// (no @objc selectors) so callbacks are safe on a plain Swift class.
final class Scheduler {
    private let state: AppState
    private var timer: Timer?
    private var wakeObserver: NSObjectProtocol?
    private let hour = 23
    private let minute = 0
    private let defaults = UserDefaults.standard

    init(state: AppState) {
        self.state = state
        wakeObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification, object: nil, queue: .main
        ) { [weak self] _ in
            self?.checkMissed()
            self?.scheduleNext()
        }
    }

    func start() {
        scheduleNext()
        checkMissed()
    }

    private func nextFireDate(after date: Date) -> Date {
        let cal = Calendar.current
        var comps = cal.dateComponents([.year, .month, .day], from: date)
        comps.hour = hour; comps.minute = minute; comps.second = 0
        var fire = cal.date(from: comps) ?? date
        if fire <= date { fire = cal.date(byAdding: .day, value: 1, to: fire) ?? fire }
        return fire
    }

    private func scheduleNext() {
        timer?.invalidate()
        let fire = nextFireDate(after: Date())
        let t = Timer(fire: fire, interval: 0, repeats: false) { [weak self] _ in
            self?.triggerIfNeeded()
            self?.scheduleNext()
        }
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    /// If we're already past today's 23:00 (e.g. the Mac was asleep), still prompt.
    private func checkMissed() {
        let cal = Calendar.current
        var comps = cal.dateComponents([.year, .month, .day], from: Date())
        comps.hour = hour; comps.minute = minute
        if let todayFire = cal.date(from: comps), Date() >= todayFire {
            triggerIfNeeded()
        }
    }

    private func triggerIfNeeded() {
        let df = DateFormatter(); df.dateFormat = "yyyy-MM-dd"
        let today = df.string(from: Date())
        guard defaults.string(forKey: "lastPromptedDay") != today else { return }
        defaults.set(today, forKey: "lastPromptedDay")
        DispatchQueue.main.async {
            self.state.openNudge()
            Chime.play()
        }
    }
}
