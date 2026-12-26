/// Every screen the debug app can open straight onto with `-TopsetScreen`
/// (`Store/ScreenTour.swift`), in the order the sweep visits them. Sign-in
/// screens need an empty phone; the rest use the week3 lifter. The workout
/// goes last, because a running workout reopens on the next launch.
enum Screens {
    /// Before anyone signs in. Welcome is what an empty phone opens on.
    static let signedOut = ["welcome", "signin-email", "signin-code", "signin-about"]

    /// With the week3 lifter on the phone.
    static let seeded = [
        "setup-about_you", "setup-first_program", "health", "gym", "import", "connect",
        "home", "programs", "programs-program", "review", "programs-build", "programs-ask", "programs-coach",
        "programs-find",
        "programs-ready",
        "programs-library",
        "programs-week",
        "changelog", "history", "history-calendar", "history-day", "exercise",
        "you", "settings-profile", "settings-units", "settings-training", "settings-connections",
        "settings-health", "settings-notifications", "settings-appearance", "settings-data",
        "settings-guide", "settings-guide-topic", "settings-account", "settings-feedback", "settings-about",
        "guide-log", "guide-rate", "guide-weight", "guide-swap", "guide-race",
        "workout", "workout-keypad", "workout-taken",
    ]
}
