import Foundation

extension Tour {
    /// What sits behind a menu, a sheet or a seeded lifter, two or more taps in:
    /// the design canvas shows each of these, so each needs its photo.
    static let canvas = liftMenus + kinds + starting + programMenus + daysAndLifts + settingsDeep + answers

    /// A lift's ⋯ in the live workout and what each line opens, then adding a lift and finishing early.
    private static let liftMenus =
        [
            lift("menu", []), lift("history", ["History"]), lift("note", ["Note"]), lift("swap", ["Swap"]),
            lift("hurts", ["This hurts"]), lift("how-to", ["How to do it"]), lift("why", ["Why this weight"]),
            lift("in-program", ["Edit in program"]), lift("remove", ["Remove"]), lift("sets", ["Sets…"]),
            lift("superset", ["Sets…", "Superset with…"]), lift("rest-pause", ["Sets…", "Rest-pause"]),
            lift("myo-reps", ["Sets…", "Myo-reps"]), lift("drop-set", ["Sets…", "Drop set"]),
        ]
        + [
            Start(name: "workout-picker", screen: "workout", taps: false, path: ["Add exercise"]),
            Start(name: "workout-minimized", screen: "workout", taps: false, path: ["Minimize"]),
            Start(name: "workout-finish-empty", screen: "workout", taps: false, path: ["Finish"]),
            Start(name: "workout-finish-early", screen: nil, seed: "mid-workout", taps: false, path: ["Finish"]),
        ]

    private static func lift(_ name: String, _ path: [String]) -> Start {
        Start(name: "lift-\(name)", screen: "workout", taps: false, path: ["More for"] + path)
    }

    /// One lift of each kind, a superset and its menu.
    private static let kinds = [
        Start(name: "every-kind", screen: nil, seed: "every-kind"),
        Start(name: "every-kind-menu", screen: nil, seed: "every-kind", taps: false, path: ["More for"]),
    ]

    /// Workouts and cardio from Today and Train, before anything is logged.
    private static let starting = [
        Start(name: "today-more", screen: "home", taps: false, path: ["More"]),
        Start(name: "today-short", screen: "home", taps: false, path: ["More", "Short on time"]),
        Start(name: "today-short-30", screen: "home", taps: false, path: ["More", "Short on time", "30 min"]),
        Start(name: "today-see-all", screen: "home", path: ["See all"]),
        Start(name: "today-see-all-year", screen: "home", seed: "year", taps: false, path: ["See all"]),
        Start(name: "today-first-month", screen: "home", seed: "first-month", taps: false),
        Start(name: "today-gaining", screen: "home", seed: "gaining", taps: false),
        Start(name: "today-stuck", screen: "home", seed: "stuck", taps: false),
        Start(name: "train-new", screen: "programs", taps: false, path: ["New program"]),
        Start(name: "empty-workout", screen: "programs", path: ["Empty workout"]),
        Start(name: "run-start", screen: "programs", taps: false, path: ["Outdoor run"]),
        Start(name: "walk-start", screen: "programs", taps: false, path: ["Outdoor walk"]),
    ]

    /// A program's ⋯, a day's lift held, and the change log's versions.
    private static let programMenus = [
        Start(name: "program-more", screen: "programs-program", taps: false, path: ["More"]),
        Start(name: "program-stop", screen: "programs-program", taps: false, path: ["More", "Stop program"]),
        Start(name: "program-delete", screen: "programs-program", taps: false, path: ["More", "Delete program"]),
        Start(name: "program-copy", screen: "programs-program", taps: false, path: ["More", "Copy into"]),
        Start(name: "program-lift", screen: "programs-program", path: ["Squat", "Back Squat"]),
        Start(name: "program-edit-day", screen: "programs-program", path: ["Edit", "Squat"]),
    ]

    /// A day's ⋯ in History and a lift's page for lifters who log other things.
    private static let daysAndLifts = [
        Start(name: "day-more", screen: "history-day", taps: false, path: ["More"]),
        Start(name: "day-edit", screen: "history-day", taps: false, path: ["More", "Edit sets"]),
        Start(name: "day-note", screen: "history-day", taps: false, path: ["More", "Add a note"]),
        Start(name: "day-share", screen: "history-day", taps: false, path: ["More", "Share workout"]),
        Start(name: "day-delete", screen: "history-day", taps: false, path: ["More", "Delete workout"]),
        Start(
            name: "history-last-month", screen: "history-calendar", seed: "year", taps: false,
            path: ["Previous month"]),
        Start(
            name: "month-recap", screen: "history-calendar", seed: "year", taps: false,
            path: ["Previous month", "\(lastMonth) recap"]),
        Start(name: "history-first-day", screen: "history", seed: "first-day", taps: false),
        Start(name: "exercise-sessions", screen: "exercise", taps: false, path: ["All sessions"]),
    ]

    /// "November" in December, as a finished month's recap is named.
    private static let lastMonth = Date.now.addingTimeInterval(-30 * 86_400).formatted(.dateTime.month(.wide))

    /// Settings a page further in than the tour's own taps go.
    private static let settingsDeep = [
        Start(name: "body-log", screen: "you", taps: false, path: ["Body", "Log body"]),
        Start(name: "body-photos", screen: "you", taps: false, path: ["Body", "Progress photos"]),
        Start(name: "body-gaining", screen: "you", seed: "gaining", taps: false, path: ["Body"]),
        Start(name: "data-export", screen: "settings-data", path: ["Export"]),
        Start(name: "units-gym", screen: "settings-units", path: ["Commercial gym"]),
        Start(name: "settings-sounds", screen: "settings-sounds", taps: false),
        Start(name: "settings-guide", screen: "you", taps: false, path: ["Guide"]),
    ]

    /// The week's answer for lifters doing well, sleeping short or running more.
    private static let answers = [
        Start(name: "coach-sleep", screen: "coach", seed: "short-sleep", taps: false),
        Start(name: "coach-runs", screen: "coach", seed: "more-runs", taps: false),
        Start(name: "coach-steady", screen: "coach", seed: "all-good", taps: false),
    ]
}
