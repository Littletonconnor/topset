/// Every screen the debug app can open straight onto with `-TopsetScreen`
/// (`Store/ScreenTour.swift`), in the order the sweep visits them. Sign-in
/// screens need an empty phone; the rest use the week3 lifter. The workout
/// goes last, because a running workout reopens on the next launch.
enum Screens {
    /// Before anyone signs in. Welcome is what an empty phone opens on.
    static let signedOut = ["welcome", "signin-email", "signin-code", "signin-about"]

    /// With the week3 lifter on the phone.
    static let seeded = [
        "setup-week", "setup-gym", "setup-progression", "setup-health", "setup-notifications",
        "setup-connect_ai", "setup-import", "setup-first_program",
        "home", "programs", "programs-program", "review", "programs-build", "programs-ask", "programs-find",
        "programs-library",
        "checkin",
        "changelog", "history", "history-calendar", "history-day", "exercise",
        "you", "settings-profile", "settings-units", "settings-training", "settings-connections",
        "settings-health", "settings-notifications", "settings-appearance", "settings-data",
        "settings-guide", "settings-guide-topic", "settings-account", "settings-feedback", "settings-about",
        "guide-log", "guide-rate", "guide-weight", "guide-swap", "guide-challenge", "guide-today",
        "workout", "workout-keypad",
    ]
}
