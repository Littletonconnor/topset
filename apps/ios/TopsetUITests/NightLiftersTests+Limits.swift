import XCTest

/// Someone with as much of everything as Topset takes (`DemoSeed+Limits.swift`): six years of workouts in kilograms,
/// fifty friends, a program of 26 seven-day weeks and the longest names. Every main page, at the usual text size and
/// again at the largest, where words and rows run out of room.
extension NightLiftersTests {
    @MainActor func limits(_ phone: MonthPhone) {
        // Six years take a while to arrive.
        guard phone.waitFor("Waiting on you", within: 240) else { return }
        for size in [nil, Launch.largestText] {
            let suffix = size == nil ? "" : "-largest"
            for screen in Self.fullScreens {
                timed("\(screen)\(suffix)", phone) { open(screen, size, on: phone) }
                // The rack's first shelf, on screen at every text size once the cardio is read.
                if screen == "history-runs" { _ = phone.waitFor("Walks", within: 30) }
                phone.keepPage("\(screen)\(suffix)", screens: size == nil ? 4 : 6, back: false)
            }
            friends(size, suffix, on: phone)
        }
        // Last of all, since a workout stays open and every screen after it would start inside it.
        for size in [nil, Launch.largestText] {
            open("workout-keypad", size, on: phone)
            phone.keepPage(size == nil ? "workout" : "workout-largest", screens: 3, back: false)
        }
    }

    /// Screens with something in them that grows.
    private static let fullScreens = [
        "home", "programs", "programs-program", "programs-week", "programs-library", "review", "history",
        "history-calendar", "history-runs", "exercise", "you", "settings-profile", "settings-body", "settings-gym",
        "settings-data",
    ]

    @MainActor private func open(_ screen: String, _ size: String?, on phone: MonthPhone) {
        phone.app.terminate()
        phone.app.launchArguments =
            ["-TopsetServer", "http://127.0.0.1:8790", "-TopsetScreen", screen]
            + (size.map { ["-UIPreferredContentSizeCategoryName", $0] } ?? [])
        phone.app.launch()
        _ = phone.app.wait(for: .runningForeground, timeout: 60)
        Launch.settle(3)
    }

    /// Friends and what opens from it, each from a fresh Today: the taps, and what to call the page.
    @MainActor private func friends(_ size: String?, _ suffix: String, on phone: MonthPhone) {
        let pages: [(name: String, taps: [String])] = [
            ("friends", []), ("all-friends", ["All friends"]), ("past-challenges", ["Past challenges"]),
            ("race", ["You’re 1st of 10"]), ("friend", ["All friends", "Riley F."]),
            ("friend-friends", ["All friends", "Riley F.", "100 friends"]),
        ]
        for page in pages {
            open("home", size, on: phone)
            guard press("Friends, See all", phone) else { continue }
            var arrived = true
            for tap in page.taps where arrived {
                Launch.settle(1)
                timed("\(page.name)\(suffix)", phone) { arrived = press(tap, phone) }
            }
            Launch.settle(1.5)
            phone.keepPage("\(page.name)\(suffix)", screens: size == nil ? 4 : 6, back: false)
        }
        open("home", size, on: phone)
        if press("Leaderboard", phone) {
            Launch.settle(1.5)
            phone.keepPage("leaderboard\(suffix)", screens: 5, back: false)
        }
    }

    @MainActor private func press(_ words: String, _ phone: MonthPhone) -> Bool {
        // Fifty friends in the largest text are some forty screens.
        for _ in 0..<48 {
            if let node = phone.look().control(words) {
                phone.press(phone.uncovered(node))
                return true
            }
            if words.hasPrefix("You’re "), let card = phone.look().control("You’re pulling ahead") {
                // The race of ten comes after the ones of two on the same shelf.
                phone.swipeShelf(at: phone.uncovered(card).point.y)
            } else {
                phone.scrollDown()
            }
        }
        phone.problem("nothing on screen says “\(words)”", keeping: "missing-\(TourCamera.slug(words))")
        return false
    }
}
