import AppKit

// Loads bundled public-domain marbles from Contents/Resources/Statues and rotates them nightly.
final class StatueLibrary {
    private var urls: [URL] = []

    init() {
        if let res = Bundle.main.resourceURL {
            let dir = res.appendingPathComponent("Statues", isDirectory: true)
            let found = (try? FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil)) ?? []
            urls = found
                .filter { ["jpg", "jpeg", "png"].contains($0.pathExtension.lowercased()) }
                .sorted { $0.lastPathComponent < $1.lastPathComponent }
        }
    }

    /// Returns a marble different from the last one shown.
    func next() -> NSImage? {
        guard !urls.isEmpty else { return nil }
        let key = "lastStatueIdx"
        let last = UserDefaults.standard.integer(forKey: key)
        var i = Int.random(in: 0..<urls.count)
        if urls.count > 1 { while i == last { i = Int.random(in: 0..<urls.count) } }
        UserDefaults.standard.set(i, forKey: key)
        return NSImage(contentsOf: urls[i])
    }
}
