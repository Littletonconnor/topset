extension Tour {
    /// The first-day guide, one start per page, then its list and a topic in
    /// You; each again in dark mode and at the largest text size. The list
    /// also opens its topics, once.
    static let guide: [Start] = {
        let pages = ["log", "rate", "weight", "swap", "race", "draft", "today"].map { "guide-\($0)" }
        let screens = pages + ["settings-guide", "settings-guide-topic"]
        return screens.map { Start(name: $0, screen: $0, taps: $0 == "settings-guide") }
            + screens.map { Start(name: "\($0)-dark", screen: $0, taps: false, appearance: "dark") }
            + screens.map {
                Start(name: "\($0)-largest-text", screen: $0, taps: false, textSize: Launch.largestText)
            }
    }()
}
