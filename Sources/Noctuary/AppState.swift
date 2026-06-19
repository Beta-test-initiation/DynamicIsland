import SwiftUI

enum Phase { case idle, nudge, writing, sealed, todos }

enum Rating: String, CaseIterable {
    case good, bad, wild
    var title: String { rawValue.capitalized }
    var sub: String {
        switch self {
        case .good: return "worth a look"
        case .bad:  return "but kept"
        case .wild: return "why not"
        }
    }
}

final class AppState: ObservableObject {
    @Published var phase: Phase = .idle
    @Published var prompt = ""
    @Published var scriptWord = "imagine"
    @Published var statue: NSImage?
    @Published var draft = ""
    @Published var rating: Rating = .good
    @Published var tags = ""
    @Published var streak = 0
    @Published var ground: Ground = .crimson

    // Notch geometry, measured once by the panel controller before the view is built.
    var topInset: CGFloat = 24
    var notchWidth: CGFloat = 200

    let store = IdeaStore()
    let statues = StatueLibrary()

    // ── To-do feature ──
    @Published var todos: [TodoItem] = TodoStore.emptyItems()
    let todoStore = TodoStore()
    private var midnightTimer: Timer?

    /// The panel controller hooks this to resize/position itself.
    var onPhaseChange: ((Phase) -> Void)?

    init() {
        streak = store.currentStreak()
        if let raw = UserDefaults.standard.string(forKey: "ground"), let g = Ground(rawValue: raw) {
            ground = g
        }
        freshContent()
        todos = todoStore.items
        if Features.dailyTodos { scheduleMidnightRollover() }
    }

    func freshContent() {
        let p = Prompts.next()
        prompt = p.0
        scriptWord = p.1
        statue = statues.next()
    }

    /// 11pm summons (with chime, triggered by the scheduler).
    func openNudge() {
        freshContent()
        draft = ""; rating = .good; tags = ""
        set(.nudge)
    }

    /// Manual capture from the menu-bar item or by clicking the idle tab.
    func captureNow() {
        if phase == .idle {
            freshContent()
            draft = ""; rating = .good; tags = ""
        }
        set(.writing)
    }

    func beginWriting() { set(.writing) }
    func dismiss() { set(.idle) }

    func inscribe() {
        let trimmed = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty {
            store.save(text: trimmed, rating: rating, tags: tags, prompt: prompt)
            streak = store.currentStreak()
        }
        set(.sealed)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.9) { [weak self] in
            guard let self, self.phase == .sealed else { return }
            self.set(.idle)
        }
    }

    func setGround(_ g: Ground) {
        ground = g
        UserDefaults.standard.set(g.rawValue, forKey: "ground")
    }

    // MARK: - To-dos

    func toggleTodos() {
        if phase == .todos { dismiss() } else { openTodos() }
    }

    func openTodos() {
        if todoStore.rolloverIfNeeded() { todos = todoStore.items }
        set(.todos)
    }

    func setTodo(_ i: Int, _ text: String) {
        guard todos.indices.contains(i) else { return }
        todos[i].text = text
        todoStore.update(todos)
    }

    func toggleDone(_ i: Int) {
        guard todos.indices.contains(i) else { return }
        todos[i].done.toggle()
        todoStore.update(todos)
    }

    var todoCompleted: Int { todoStore.todayStat().completed }
    var todoTotal: Int { todoStore.todayStat().total }
    func todoStreak() -> Int { todoStore.streak() }
    func todoWeek() -> [TodoStore.DayStat?] { todoStore.week() }

    private func scheduleMidnightRollover() {
        midnightTimer?.invalidate()
        let comps = DateComponents(hour: 0, minute: 0, second: 2)
        guard let next = Calendar.current.nextDate(after: Date(), matching: comps,
                                                   matchingPolicy: .nextTime) else { return }
        let t = Timer(fire: next, interval: 0, repeats: false) { [weak self] _ in
            guard let self else { return }
            if self.todoStore.rolloverIfNeeded() {
                self.todos = self.todoStore.items
                if self.phase == .todos { self.objectWillChange.send() }
            }
            self.scheduleMidnightRollover()
        }
        RunLoop.main.add(t, forMode: .common)
        midnightTimer = t
    }

    private func set(_ p: Phase) {
        phase = p
        onPhaseChange?(p)
    }
}
