import Foundation

/// Where the canvas tour starts: every screen the debug app opens straight
/// onto with `-TopsetScreen` (`Store/ScreenTour.swift`), grouped the way the
/// design canvas pages are. `FlowTourTests` photographs each one, scrolled
/// through, and every screen one tap away from it.
enum Tour {
    /// One screen the tour opens. `screen` nil is what the app opens on.
    struct Start {
        var name: String
        let screen: String?
        var seeded = true
        /// The DemoSeed lifter, such as week3 or year.
        var seed = "week3"
        /// Whether the tour also opens each screen one tap away.
        var taps = true
        /// What to tap after launch to reach the start, each the beginning
        /// of a button's name, such as ["Squat"] for a program's Squat day.
        var path: [String] = []
        /// "light" or "dark".
        var appearance = "light"
        /// A Dynamic Type category to launch in; nil is the phone's own.
        var textSize: String?
        /// Screens' worth of scrolling to keep, where the usual five miss the end.
        var pages: Int?
    }

    /// Before anyone signs in, from an empty phone.
    static let signedOut = [
        Start(name: "welcome", screen: nil, seeded: false),
        Start(name: "signin-email", screen: "signin-email", seeded: false),
        Start(name: "signin-code", screen: "signin-code", seeded: false),
    ]

    /// What Topset asks once it helps, as signing up asks nothing.
    static let setup = ["about-you", "health", "gym", "import", "connect"].map { (page: String) in
        Start(name: "setup-\(page)", screen: page)
    }

    /// The Today tab.
    static let today = [Start(name: "home", screen: "home")]

    /// The live workout and its keypad.
    static let workout = ["workout", "workout-keypad", "workout-taken"].map { Start(name: $0, screen: $0) }

    /// The History tab, a day and a lift.
    static let history = ["history", "history-calendar", "history-day", "exercise"].map { Start(name: $0, screen: $0) }

    /// The You tab and every settings page.
    static let you =
        [Start(name: "you", screen: "you")]
        + [
            "profile", "gym", "training", "connections", "health", "notifications", "appearance", "data",
            "account", "feedback", "about",
        ].map { Start(name: "settings-\($0)", screen: "settings-\($0)") }

    /// The same screens for other lifters: a first day, no program and no
    /// AI, a workout under way, back after a layoff, kilograms, a year in, and a runner. The no-AI states
    /// come first and get their taps too.
    static let states = [
        Start(name: "home-just-signed-up", screen: "home", seed: "just-signed-up"),
        Start(name: "home-no-program", screen: "home", seed: "no-program"),
        Start(name: "home-first-day", screen: "home", seed: "first-day"),
        Start(name: "programs-no-program", screen: "programs", seed: "no-program"),
        Start(name: "history-no-program", screen: "history", seed: "no-program", taps: false),
        Start(name: "home-mid-workout", screen: "home", seed: "mid-workout"),
        Start(name: "home-layoff", screen: "home", seed: "layoff", taps: false),
        Start(name: "home-time-off", screen: "home", seed: "time-off", taps: false),
        Start(name: "home-kilograms", screen: "home", seed: "kilograms", taps: false),
        Start(name: "home-year", screen: "home", seed: "year", taps: false),
        Start(name: "history-year", screen: "history", seed: "year", taps: false),
        Start(name: "history-runner", screen: "history", seed: "runner", taps: false),
        Start(name: "history-runs", screen: "history-runs", seed: "runner"),
        Start(name: "history-bike", screen: "history-bike", seed: "runner"),
        Start(name: "history-spin", screen: "history-spin", seed: "runner", taps: false),
        Start(name: "exercise-year", screen: "exercise", seed: "year", taps: false),
    ]

    /// The main screens again in dark mode and at the largest text size, where a layout breaks first.
    static let looks =
        ["home", "workout", "programs", "history", "you"].map { (name: String) in
            Start(name: "\(name)-dark", screen: name, taps: false, appearance: "dark")
        }
        + ["home", "workout", "programs", "history"].map { (name: String) in
            Start(name: "\(name)-largest-text", screen: name, taps: false, textSize: Launch.largestText)
        }

    /// Screens two or more taps in, reached by tapping `path` first.
    static let deep =
        [
            Start(name: "program-day", screen: "programs-program", path: ["Squat"]),
            Start(name: "program-week", screen: "programs-program", path: ["Week 4"]),
            Start(name: "program-edit", screen: "programs-program", path: ["Edit"]),
            Start(name: "program-goals", screen: "programs-program", path: ["Goals"]),
            Start(name: "whats-next", screen: "week", seed: "last-week"),
            Start(name: "week", screen: "week", seed: "stuck"),
            Start(name: "bring-up", screen: "bring-up"),
            Start(name: "programs-all", screen: "programs-library"),
            Start(name: "programs-run", screen: "programs", path: ["All cardio"]),
            Start(name: "review-edit-first", screen: "review", path: ["Edit first"]),
            Start(name: "you-body", screen: "you", path: ["Body"]),
            Start(name: "you-friends", screen: "you", path: ["Friends"]),
            Start(name: "you-wearables", screen: "you", path: ["Health and wearables"]),
            Start(name: "you-wearables-connect", screen: "you", path: ["Health and wearables", "Connect a wearable"]),
        ] + weight

    /// Every friends screen and sheet: Friends, a friend, the rack on a lift's page, every kind
    /// of challenge, results, trophies, a friend's workout and adding, then the
    /// full bar, a friend's link, one friend with nothing running and no friends.
    static let friends =
        [
            friend("friends", ["Friends"]), friend("friends-lifts", ["Friends", "Riley, Push", "All 6 lifts"]),
            friend("friends-page", ["Friends", "Riley, Push"]), friend("races-past", ["Friends", "Past challenges"]),
            friend("friends-lift-percent", ["Friends", "Riley, Push", "Barbell Bench Press"]),
            friend("friends-lift-weights", ["Friends", "Your bar’s higher", "Maya’s Barbell Bench Press"]),
            friend("friends-workout", ["Friends", "Riley, Push", "Push, today"]),
            friend("friends-add", ["Friends", "Add", "Add friends"]),
            friend("friends-sharing", ["Friends", "Add", "Add friends", "What friends see"]),
            friend("races-start", ["Friends", "Add", "New challenge"]),
            friend("races-all", ["Friends", "Add", "New challenge", "All challenges"]),
            friend("races-pick-lift", ["Friends", "Add", "New challenge", "Raise the bar", "Lift"]),
            friend("races-workouts", ["Friends", "Riley’s pulling ahead"]),
            friend("races-lift", ["Friends", "Your bar’s higher"]), friend("races-invite", ["Friends", "Answer"]),
            friend("races-distance", ["Friends", "You’re 1.3 mi ahead"]),
            friend("races-several", ["Friends", "You’re 2nd of 3"]),
            friend("races-result", ["You won Walks and runs"]),
            friend("races-lost", ["Friends", "Past challenges", "Riley won"]),
            friend("friends-trophy", ["Friends", "Past challenges", "Plan kept"]),
        ]
        + [
            Start(name: "home-progress", screen: "home", seed: "friends", taps: false, path: ["See all"]),
            Start(name: "lift-rack", screen: "exercise", seed: "friends", taps: false, path: ["Strength level"]),
            Start(
                name: "lift-rack-levels", screen: "exercise", seed: "friends", taps: false,
                path: ["Strength level", "How levels work"]),
            Start(name: "friends-today", screen: "home", seed: "friends", taps: false),
            Start(name: "friends-today-faces", screen: "home", seed: "first-friend", taps: false),
            Start(
                name: "friends-full-bar", screen: "home", seed: "full-bar", taps: false,
                path: ["You filled your bar"]),
            Start(
                name: "friends-trail", screen: "home", seed: "full-bar", taps: false,
                path: ["Friends", "This week’s trail"]),
            Start(name: "friends-invite", screen: "friend-invite", taps: false),
            Start(name: "friends-invite-already", screen: "friend-invite-friends", taps: false),
            Start(name: "friends-invite-dead", screen: "friend-invite-dead", taps: false),
            Start(name: "friends-none", screen: "home", taps: false, path: ["Train with a friend"]),
            Start(name: "friends-first", screen: "home", seed: "first-friend", taps: false, path: ["Friends"]),
        ] + games + together + theirFriends

    /// A look at each main screen on a wide display, for the `duo` set.
    static let wide: [Start] = {
        let groups: [[Start]] = [
            Array(signedOut.prefix(1)), Array(setup.prefix(1)), today, workout, Array(programs.prefix(3)), history,
            Array(you.prefix(2)), Array(deep.prefix(1)), Array(friends.prefix(2)),
        ]
        return groups.flatMap(\.self).map { (start: Start) -> Start in
            var wide = start
            wide.name += "-wide"
            wide.taps = false
            return wide
        }
    }()

    /// Dark mode past the main tabs.
    static let dark =
        (friends + quiet).map { start in
            var start = start
            start.name += "-dark"
            start.appearance = "dark"
            return start
        }

    /// The largest text size past the main tabs, where rows and pairs of buttons run out of room.
    static let largestText =
        (friends + quiet).map { start in
            var start = start
            // Friends runs long in the largest text, and its links sit at the end.
            start.pages = start.name == "friends" ? 12 : nil
            start.name += "-largest-text"
            start.textSize = Launch.largestText
            return start
        }

    /// One look each, no taps: programs, history, settings, setup and sign-in.
    private static let quiet: [Start] =
        (signedOut + programs + history + you + setup + deep).filter {
            [
                "welcome", "signin-code", "programs-program", "programs-build", "review", "programs-week", "changelog",
                "history-calendar", "history-day", "exercise", "settings-profile", "settings-connections",
                "settings-appearance", "settings-data", "setup-about-you", "setup-health",
                "program-day", "program-edit", "programs-all", "you-body",
            ].contains($0.name)
        }.map { start in
            var start = start
            start.taps = false
            return start
        }
}

extension Tour {
    /// Gaining, holding or losing weight: the choice, and the goal on Body. Then a sore lift coming back, and a
    /// muscle's own number of sets, maxes that step up, a max day, legs after a long run, and a new lifter's first month.
    private static let weight = [
        Start(name: "weight-goal", screen: "weight-goal"),
        Start(name: "weight-trail", screen: "settings-body", seed: "gaining"),
        Start(name: "way-back", screen: "way-back", seed: "sore"),
        Start(name: "own-sets", screen: "own-sets", seed: "own-sets"),
        Start(name: "max-steps", screen: "max-steps", seed: "percent"),
        Start(name: "max-day", screen: "max-day", seed: "max-day"),
        Start(name: "max-day-setup", screen: "max-day"),
        Start(name: "max-day-weeks", screen: "max-day-weeks"),
        Start(name: "max-day-today", screen: "home", seed: "max-day"),
        Start(name: "max-day-attempts", screen: "home", seed: "max-day", taps: false, path: ["Start max day"]),
        Start(name: "max-day-heavy-rep", screen: "home", seed: "max-week", taps: false, path: ["Start Lower B"]),
        Start(name: "legs-after-run", screen: "home", seed: "long-run"),
        Start(name: "first-month", screen: "first-month", seed: "first-month"),
    ]

    /// A friend's friends, from the count under their name.
    private static let theirFriends = [
        friend("friends-their-friends", ["Friends", "Riley, Push", "5 friends"])
    ]

    private static func friend(_ name: String, _ path: [String]) -> Start {
        Start(name: name, screen: "home", seed: "friends", taps: false, path: path)
    }
}
