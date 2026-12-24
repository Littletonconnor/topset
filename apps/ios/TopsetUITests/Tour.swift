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
        Start(name: "signin-about", screen: "signin-about", seeded: false),
    ]

    /// Setup's two pages, then what Topset asks later in their place.
    static let setup =
        ["about_you", "first_program"].map { Start(name: "setup-\($0)", screen: "setup-\($0)") }
        + ["health", "gym", "import", "connect"].map { (page: String) in Start(name: "setup-\(page)", screen: page) }

    /// The Today tab.
    static let today = [Start(name: "home", screen: "home")]

    /// The live workout and its keypad.
    static let workout = ["workout", "workout-keypad", "workout-taken"].map { Start(name: $0, screen: $0) }

    /// The Programs tab, its program, drafts, building, check-ins and change
    /// log, then a ready-made program from its questions down to one lift.
    static let programs =
        [
            "programs", "programs-program", "review", "programs-build", "programs-ask", "programs-find",
            "programs-library", "checkin", "changelog",
        ].map { Start(name: $0, screen: $0) } + [
            Start(name: "ready-days", screen: "programs-find", taps: false, path: ["Muscle all over"]),
            Start(name: "ready-program", screen: "programs-find", path: ["Muscle all over", "4 days"]),
            Start(name: "ready-day", screen: "programs-find", path: ["Muscle all over", "4 days", "Mon, Upper A"]),
        ]

    /// The History tab, a day and a lift.
    static let history = ["history", "history-calendar", "history-day", "exercise"].map { Start(name: $0, screen: $0) }

    /// The You tab and every settings page.
    static let you =
        [Start(name: "you", screen: "you")]
        + [
            "profile", "units", "training", "connections", "health", "notifications", "appearance", "data",
            "account", "feedback", "about",
        ].map { Start(name: "settings-\($0)", screen: "settings-\($0)") }

    /// The same screens for other lifters: a first day, no program and no
    /// AI, a workout under way, back after a layoff, kilograms, a year in, and a runner. The no-AI states
    /// come first and get their taps too.
    static let states = [
        Start(name: "home-no-program", screen: "home", seed: "no-program"),
        Start(name: "home-first-day", screen: "home", seed: "first-day"),
        Start(name: "programs-no-program", screen: "programs", seed: "no-program"),
        Start(name: "history-no-program", screen: "history", seed: "no-program", taps: false),
        Start(name: "home-mid-workout", screen: "home", seed: "mid-workout"),
        Start(name: "home-layoff", screen: "home", seed: "layoff", taps: false),
        Start(name: "home-kilograms", screen: "home", seed: "kilograms", taps: false),
        Start(name: "home-year", screen: "home", seed: "year", taps: false),
        Start(name: "history-year", screen: "history", seed: "year", taps: false),
        Start(name: "history-runner", screen: "history", seed: "runner", taps: false),
        Start(name: "history-runs", screen: "history-runs", seed: "runner"),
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
    static let deep = [
        Start(name: "program-day", screen: "programs-program", path: ["Squat"]),
        Start(name: "program-week", screen: "programs-program", path: ["Week 4"]),
        Start(name: "program-edit", screen: "programs-program", path: ["Edit"]),
        Start(name: "program-goals", screen: "programs-program", path: ["Goals"]),
        Start(name: "program-checkins", screen: "programs-program", path: ["Check-ins"]),
        Start(name: "programs-all", screen: "programs-library"),
        Start(name: "programs-run", screen: "programs", path: ["Cardio"]),
        Start(name: "review-edit-first", screen: "review", path: ["Edit first"]),
        Start(name: "you-body", screen: "you", path: ["Body"]),
        Start(name: "you-friends", screen: "you", path: ["Friends"]),
        Start(name: "you-runs", screen: "you", path: ["Apple Health", "Cardio from your apps"]),
    ]

    /// Every friends screen and sheet: Friends, a friend, strength, every kind
    /// of challenge, results, trophies, the recap, sharing and adding, then the
    /// full bar, a friend's link, one friend with nothing running and no friends.
    static let friends =
        [
            friend("friends", ["Friends"]), friend("friends-page", ["Friends", "Riley, 3 of 4"]),
            friend("friends-lift-percent", ["Friends", "Riley, 3 of 4", "Barbell Bench Press"]),
            friend("friends-lift-weights", ["Friends", "Riley, 3 of 4", "Barbell Bench Press", "Maya"]),
            friend("friends-board", ["Friends", "Strength", "See all"]),
            friend("friends-recap", ["Friends", lastMonth]), friend("friends-add", ["Friends", "Add", "Add friends"]),
            friend("friends-recap-share", ["Friends", lastMonth, "Share"]),
            friend("friends-sharing", ["Friends", "Add", "Add friends", "What friends see"]),
            friend("races-start", ["Friends", "Add", "New challenge"]),
            friend("races-pick-lift", ["Friends", "Add", "New challenge", "One lift", "Pick a lift"]),
            friend("races-workouts", ["Friends", "Riley is ahead of you"]),
            friend("races-lift", ["Friends", "You’re ahead of Maya"]), friend("races-invite", ["Friends", "Answer"]),
            friend("races-distance", ["Friends", "1.3 mi ahead of Jo"]),
            friend("races-together", ["Friends", "Week together with Jo"]),
            friend("races-together-waiting", ["Friends", "Week together with Theo"]),
            friend("races-result", ["Your challenge with Jo is over"]),
            friend("races-past", ["Friends", "Past challenges"]), friend("friends-strength", ["Friends", "Strength"]),
            friend("races-result-share", ["Your challenge with Jo is over", "Share"]),
            friend("races-lost", ["Friends", "Past challenges", "Riley won"]),
            friend("friends-trophy", ["Friends", "Past challenges", "Plan kept"]),
        ]
        + [
            Start(name: "home-progress", screen: "home", seed: "friends", taps: false, path: ["See all"]),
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
        ]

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
                "welcome", "signin-code", "programs-program", "programs-build", "review", "checkin", "changelog",
                "history-calendar", "history-day", "exercise", "settings-profile", "settings-connections",
                "settings-appearance", "settings-data", "setup-about_you", "setup-health", "setup-first_program",
                "program-day", "program-edit", "programs-all", "you-body",
            ].contains($0.name)
        }.map { start in
            var start = start
            start.taps = false
            return start
        }
}

extension Tour {
    private static func friend(_ name: String, _ path: [String]) -> Start {
        Start(name: name, screen: "home", seed: "friends", taps: false, path: path)
    }

    /// The month before this one, as its recap row starts.
    private static var lastMonth: String {
        let month = Calendar.current.date(byAdding: .month, value: -1, to: .now) ?? .now
        return month.formatted(.dateTime.month(.wide))
    }
}
