extension Tour {
    /// The Train tab, its program, drafts, building, a finished week and change
    /// log, then a ready-made program from its questions down to one lift.
    static let programs =
        [
            "programs", "programs-program", "review", "programs-build", "programs-ask", "programs-coach",
            "programs-find",
            "programs-ready",
            "programs-library", "programs-week", "changelog",
        ].map { Start(name: $0, screen: $0) } + [
            Start(name: "ready-days", screen: "programs-find", taps: false, path: ["Muscle all over"]),
            Start(name: "ready-program", screen: "programs-find", path: ["Muscle all over", "4 days"]),
            Start(name: "ready-day", screen: "programs-find", path: ["Muscle all over", "4 days", "Mon, Upper A"]),
        ]
}
