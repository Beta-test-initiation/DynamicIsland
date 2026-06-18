import Foundation

// Guiding questions (kept practical, not precious) paired with a script word for the headline.
enum Prompts {
    static let items: [(String, String)] = [
        ("What problem refused to leave you alone today?", "imagine"),
        ("What did you wish, today, already existed?", "what if"),
        ("Whose hour would you give back to them?", "ventures"),
        ("What felt broken, slow, or quietly absurd?", "conjure"),
        ("Given a week and little coin — what would you attempt?", "dare"),
        ("What would you build if it could not fail?", "imagine"),
        ("What did someone complain about within earshot today?", "what if"),
        ("Where did you waste time you will never recover?", "ventures"),
        ("What would make today's work half as tedious?", "conjure"),
        ("What do you keep explaining to people that a tool could?", "dare"),
    ]

    static func next() -> (String, String) {
        let key = "lastPromptIdx"
        let last = UserDefaults.standard.integer(forKey: key)
        var i = Int.random(in: 0..<items.count)
        if items.count > 1 { while i == last { i = Int.random(in: 0..<items.count) } }
        UserDefaults.standard.set(i, forKey: key)
        return items[i]
    }
}
