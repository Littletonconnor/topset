/// Every screen the debug app can open straight onto with `-TopsetScreen`
/// (`Store/ScreenTour.swift`), in the order the sweep visits them. Sign-in
/// screens need an empty phone; the rest use the week3 lifter. The workout
/// goes last, because a running workout reopens on the next launch.
enum Screens {
    /// Before anyone signs in. Welcome is what an empty phone opens on.
    static let signedOut = ["welcome", "signin-invite", "signin-email", "signin-code"]

    /// With the week3 lifter on the phone.
    static let seeded = [
        "about-you", "health", "gym", "import", "connect",
        "home", "programs", "programs-program", "review", "programs-build", "programs-ask", "programs-coach",
        "programs-find",
        "programs-ready",
        "programs-library",
        "programs-week", "hiit",
        "changelog", "history", "history-calendar", "history-day", "exercise",
        "you", "settings-profile", "settings-people", "settings-gym", "settings-training", "settings-connections",
        "settings-health", "settings-notifications", "settings-appearance", "settings-data",
        "settings-guide", "settings-guide-topic", "settings-account", "settings-feedback", "settings-about",
        "settings-plan", "settings-plan-paying", "settings-plan-failed", "settings-plan-gift",
        "membership-week", "membership-over",
        "guide-log", "guide-rate", "guide-weight", "guide-swap", "guide-race",
        "workout", "workout-keypad", "workout-taken",
    ]
}
