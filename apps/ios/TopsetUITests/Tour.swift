/// Where the canvas tour starts: every screen the debug app opens straight
/// onto with `-TopsetScreen` (`Store/ScreenTour.swift`), grouped the way the
/// design canvas pages are. `FlowTourTests` photographs each one, scrolled
/// through, and every screen one tap away from it.
enum Tour {
    /// One screen the tour opens. `screen` nil is what the app opens on.
    struct Start {
        let name: String
        let screen: String?
        var seeded = true
    }

    /// Before anyone signs in, from an empty phone.
    static let signedOut = [
        Start(name: "welcome", screen: nil, seeded: false),
        Start(name: "signin-email", screen: "signin-email", seeded: false),
        Start(name: "signin-code", screen: "signin-code", seeded: false),
        Start(name: "signin-about", screen: "signin-about", seeded: false),
    ]

    /// Every setup step, reopened on a lifter who has everything else done.
    static let setup = [
        "week", "gym", "progression", "health", "notifications", "connect_ai", "import", "first_program",
    ]
    .map { Start(name: "setup-\($0)", screen: "setup-\($0)") }

    /// The Today tab.
    static let today = [Start(name: "home", screen: "home")]

    /// The live workout and its keypad.
    static let workout = ["workout", "workout-keypad"].map { Start(name: $0, screen: $0) }

    /// The Programs tab, its program, drafts, building, check-ins and change log.
    static let programs = [
        "programs", "programs-program", "review", "programs-build", "programs-ask", "programs-library", "checkin",
        "changelog",
    ].map { Start(name: $0, screen: $0) }

    /// The History tab, a day and a lift.
    static let history = ["history", "history-calendar", "history-day", "exercise"].map { Start(name: $0, screen: $0) }

    /// The You tab and every settings page.
    static let you =
        [Start(name: "you", screen: "you")]
        + [
            "profile", "units", "training", "connections", "health", "notifications", "appearance", "data", "account",
            "feedback", "about",
        ].map { Start(name: "settings-\($0)", screen: "settings-\($0)") }
}
