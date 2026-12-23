extension Tour {
    /// The first-day guide, one start per page, then its list and a topic in
    /// You; each again in dark mode and at the largest text size.
    static let guide: [Start] = {
        let screens =
            ["log", "rate", "weight", "swap", "race", "draft", "today"].map { "guide-\($0)" }
            + ["settings-guide", "settings-guide-topic"]
        return screens.map { Start(name: $0, screen: $0, taps: false) }
            + screens.map { Start(name: "\($0)-dark", screen: $0, taps: false, appearance: "dark") }
            + screens.map {
                Start(name: "\($0)-largest-text", screen: $0, taps: false, textSize: Launch.largestText)
            }
    }()
}
