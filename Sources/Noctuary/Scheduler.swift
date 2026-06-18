import AppKit

// Fires the summons at 23:00 daily. Survives sleep/wake and missed windows,
// and never triggers twice in one day.
final class Scheduler {
    private let state: AppState
    private var timer: Timer?
    private let hour = 23
    private let minute = 0
    private let defaults = UserDefaults.standard

    init(state: AppState) {
        self.state = state
        NSWorkspace.shared.notificationCenter.addObserver(
            self, selector: #selector(wake), name: NSWorkspace.didWakeNotification, object: nil)
    }

    func start() {
        scheduleNext()
        checkMissed()
    }

    @objc private func wake() {
        checkMissed()
        scheduleNext()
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
        let t = Timer(fireAt: fire, interval: 0, target: self,
                      selector: #selector(fired), userInfo: nil, repeats: false)
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    @objc private func fired() {
        triggerIfNeeded()
        scheduleNext()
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
