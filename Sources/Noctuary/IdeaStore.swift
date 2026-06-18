import AppKit

// Writes one Markdown note per idea into <vault>/Ideas, with analysis-ready YAML frontmatter,
// and maintains a Dataview dashboard note at the vault root.
final class IdeaStore {
    private let defaults = UserDefaults.standard
    private let defaultVault = NSHomeDirectory() + "/Desktop/Obsidian/Startup_Ideas"

    var vaultPath: String {
        get { defaults.string(forKey: "vaultPath") ?? defaultVault }
        set { defaults.set(newValue, forKey: "vaultPath") }
    }

    private var ideasDir: URL {
        URL(fileURLWithPath: vaultPath).appendingPathComponent("Ideas", isDirectory: true)
    }

    func totalCount() -> Int {
        let files = (try? FileManager.default.contentsOfDirectory(at: ideasDir, includingPropertiesForKeys: nil)) ?? []
        return files.filter { $0.pathExtension.lowercased() == "md" }.count
    }

    func save(text: String, rating: Rating, tags: String, prompt: String) {
        let fm = FileManager.default
        try? fm.createDirectory(at: ideasDir, withIntermediateDirectories: true)

        let now = Date()
        let dateStr = format(now, "yyyy-MM-dd")
        let timeFile = format(now, "HHmm")
        let timeStr  = format(now, "HH:mm")

        let slug = slugify(text)
        let base = "\(dateStr) \(timeFile)" + (slug.isEmpty ? "" : " — \(slug)")
        let url = uniqueURL(for: base)

        let extraTags = tags
            .split(whereSeparator: { $0 == "," || $0 == " " || $0 == "#" })
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        let allTags = (["startup-idea"] + extraTags).map { "\"\($0)\"" }.joined(separator: ", ")
        let safePrompt = prompt.replacingOccurrences(of: "\"", with: "'")

        var md = "---\n"
        md += "date: \(dateStr)\n"
        md += "time: \"\(timeStr)\"\n"
        md += "rating: \(rating.rawValue)\n"
        md += "tags: [\(allTags)]\n"
        md += "prompt: \"\(safePrompt)\"\n"
        md += "source: noctuary\n"
        md += "---\n\n"
        md += text + "\n"

        try? md.write(to: url, atomically: true, encoding: .utf8)
        ensureIndex()
        bumpStreak(today: dateStr)
    }

    // MARK: helpers

    private func format(_ d: Date, _ f: String) -> String {
        let df = DateFormatter(); df.dateFormat = f; return df.string(from: d)
    }

    private func slugify(_ s: String) -> String {
        let words = s.lowercased()
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { !$0.isEmpty }
        return words.prefix(6).joined(separator: "-")
    }

    private func uniqueURL(for base: String) -> URL {
        var candidate = ideasDir.appendingPathComponent(base + ".md")
        var n = 2
        while FileManager.default.fileExists(atPath: candidate.path) {
            candidate = ideasDir.appendingPathComponent("\(base) (\(n)).md")
            n += 1
        }
        return candidate
    }

    private func ensureIndex() {
        let url = URL(fileURLWithPath: vaultPath).appendingPathComponent("Startup Ideas — Ledger.md")
        guard !FileManager.default.fileExists(atPath: url.path) else { return }
        let content = """
        # Startup Ideas — Ledger
        *Kept nightly by Noctuary. Every note in `Ideas/` is one idea; the frontmatter makes the whole \
        collection queryable for later pattern-finding (install the **Dataview** plugin to light up the tables below).*

        ## All entries
        ```dataview
        table rating as "Verdict", join(tags, ", ") as "Tags", time as "Hour"
        from "Ideas"
        sort file.name desc
        ```

        ## By verdict
        ```dataview
        table length(rows) as "Count"
        from "Ideas"
        group by rating
        ```

        ## By tag
        ```dataview
        table length(rows) as "Count"
        from "Ideas"
        flatten tags
        group by tags
        sort length(rows) desc
        ```
        """
        try? content.write(to: url, atomically: true, encoding: .utf8)
    }

    // MARK: streak

    func currentStreak() -> Int { defaults.integer(forKey: "streakCount") }

    private func bumpStreak(today: String) {
        let last = defaults.string(forKey: "lastEntryDay")
        if last == today { return }                       // already counted an idea today

        let df = DateFormatter(); df.dateFormat = "yyyy-MM-dd"
        let cal = Calendar.current
        var streak = defaults.integer(forKey: "streakCount")
        if let lastStr = last, let lastDate = df.date(from: lastStr),
           let nextDay = cal.date(byAdding: .day, value: 1, to: lastDate),
           df.string(from: nextDay) == today {
            streak += 1
        } else {
            streak = 1
        }
        defaults.set(streak, forKey: "streakCount")
        defaults.set(today, forKey: "lastEntryDay")
    }

    // MARK: menu actions

    func revealVault() {
        try? FileManager.default.createDirectory(at: ideasDir, withIntermediateDirectories: true)
        NSWorkspace.shared.activateFileViewerSelecting([ideasDir])
    }

    func chooseVault() {
        let p = NSOpenPanel()
        p.canChooseDirectories = true
        p.canChooseFiles = false
        p.allowsMultipleSelection = false
        p.prompt = "Use as vault"
        p.directoryURL = URL(fileURLWithPath: vaultPath)
        NSApp.activate(ignoringOtherApps: true)
        if p.runModal() == .OK, let u = p.url { vaultPath = u.path }
    }
}
