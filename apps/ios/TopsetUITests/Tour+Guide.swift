extension Tour {
    /// The guide's practice, one start per page, then its list and a topic in
    /// You; each again in dark mode and at the largest text size. After those,
    /// what each page's tap opens, and every topic.
    static let guide: [Start] = {
        let pages = ["form", "log", "rate", "weight", "swap", "race", "draft"].map { "guide-\($0)" }
        let screens = pages + ["settings-guide", "settings-guide-topic"]
        return screens.map { Start(name: $0, screen: $0, taps: false) }
            + screens.map { Start(name: "\($0)-dark", screen: $0, taps: false, appearance: "dark") }
            + screens.map {
                Start(name: "\($0)-largest-text", screen: $0, taps: false, textSize: Launch.largestText)
            }
            + guideTaps + topics.map { Start(name: "topic-\($0)", screen: "settings-guide-topic-\($0)", taps: false) }
    }()

    /// Each page of the guide once its lifter has done what the card asks.
    private static let guideTaps = [
        tapped("form", ["More for", "How to do it"]), tapped("log", ["Log set 1"]), tapped("rate", ["Add RPE"]),
        tapped("weight", ["Barbell Bench Press"]),
        tapped("swap", ["More for"], name: "menu"), tapped("swap", ["More for", "Swap"]),
        tapped("race", ["First to 100 push-ups"]), tapped("draft", ["Accept"]),
    ]

    private static func tapped(_ page: String, _ path: [String], name: String = "tapped") -> Start {
        Start(name: "guide-\(page)-\(name)", screen: "guide-\(page)", taps: false, path: path)
    }

    /// The ids in `GuideTopic`, in the list's order.
    private static let topics = [
        "log-set", "rate-set", "fix-set", "rest", "warm-up", "order", "swap", "hurts", "supersets", "lock-screen",
        "siri",
        "how-to", "program", "weights", "change-day", "short-time", "missed-day", "goals", "undo", "find-lift",
        "look-back", "pinned", "body",
        "run", "add-friend", "bar-and-trail", "challenge",
        "trophies", "connect-ai", "review-draft", "offline", "import", "export", "gym", "health", "wearables",
    ]
}
