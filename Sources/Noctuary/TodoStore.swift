import Foundation

struct TodoItem: Codable, Equatable {
    var text: String = ""
    var done: Bool = false
}

// Local-only persistence for the daily to-dos and the consistency history.
// Lives in ~/Library/Application Support/Noctuary/todos.json — nothing leaves the machine.
final class TodoStore {
    struct DayStat: Codable, Equatable { var completed: Int; var total: Int }

    private struct Model: Codable {
        var day: String
        var items: [TodoItem]
        var history: [String: DayStat]
    }

    private var model: Model
    private let url: URL

    init() {
        let fm = FileManager.default
        let dir = (fm.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
                   ?? URL(fileURLWithPath: NSHomeDirectory()))
            .appendingPathComponent("Noctuary", isDirectory: true)
        try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
        url = dir.appendingPathComponent("todos.json")

        if let data = try? Data(contentsOf: url),
           let m = try? JSONDecoder().decode(Model.self, from: data) {
            model = m
        } else {
            model = Model(day: TodoStore.today(), items: TodoStore.emptyItems(), history: [:])
        }
        rolloverIfNeeded()
    }

    // MARK: day helpers

    static func today() -> String { key(for: Date()) }
    static func key(for date: Date) -> String {
        let df = DateFormatter(); df.dateFormat = "yyyy-MM-dd"; return df.string(from: date)
    }
    static func emptyItems() -> [TodoItem] { [TodoItem(), TodoItem(), TodoItem()] }

    // MARK: access

    var items: [TodoItem] { model.items }

    /// Clears the list if the calendar day has changed. Returns true if it reset.
    @discardableResult
    func rolloverIfNeeded() -> Bool {
        let t = TodoStore.today()
        guard model.day != t else { return false }
        model.day = t
        model.items = TodoStore.emptyItems()
        persist()
        return true
    }

    func update(_ items: [TodoItem]) {
        model.items = items
        let nonEmpty = items.filter { !$0.text.trimmingCharacters(in: .whitespaces).isEmpty }
        let total = nonEmpty.count
        let completed = nonEmpty.filter { $0.done }.count
        if total == 0 {
            model.history[model.day] = nil
        } else {
            model.history[model.day] = DayStat(completed: completed, total: total)
        }
        persist()
    }

    func todayStat() -> DayStat { model.history[model.day] ?? DayStat(completed: 0, total: 0) }

    /// Consecutive days (ending today/yesterday) with at least one task completed.
    /// Today counting as "not yet done" doesn't break the chain.
    func streak() -> Int {
        let cal = Calendar.current
        var count = 0
        for offset in 0..<400 {
            guard let d = cal.date(byAdding: .day, value: -offset, to: Date()) else { break }
            let stat = model.history[TodoStore.key(for: d)]
            if let stat, stat.completed > 0 {
                count += 1
            } else if offset == 0 {
                continue                  // today not done yet — keep looking back
            } else {
                break
            }
        }
        return count
    }

    /// Last 7 days, oldest → today.
    func week() -> [DayStat?] {
        let cal = Calendar.current
        var out: [DayStat?] = []
        for offset in stride(from: 6, through: 0, by: -1) {
            if let d = cal.date(byAdding: .day, value: -offset, to: Date()) {
                out.append(model.history[TodoStore.key(for: d)])
            } else {
                out.append(nil)
            }
        }
        return out
    }

    private func persist() {
        if let data = try? JSONEncoder().encode(model) {
            try? data.write(to: url, options: .atomic)
        }
    }
}
