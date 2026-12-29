import XCTest

/// Training on the month's phone: every set logged the way a lifter does, with
/// a weight typed where Topset has none yet, minutes passing between sets, and
/// whatever went wrong kept as a picture.
extension MonthPhone {
    struct Training {
        /// Reps to type over the plan's on each lift's last set, for a workout that goes badly.
        var lastSetReps: Int?
        /// Leave this many sets undone, then finish.
        var leaveSets = 0
        /// A lift to stop at, by the start of its name, and what to do there.
        var at: (lift: String, run: @MainActor () -> Void)?
        /// Do something once this many sets are in.
        var after: (sets: Int, run: @MainActor () -> Void)?
        /// Rate the sets that went without from the summary.
        var addsRPE = false
    }

    /// The strip's tiles: each lift, its sets logged and its sets.
    struct Tile {
        let name: String
        let done: Int
        let of: Int
        let isOpen: Bool
    }

    private func tiles(_ screen: MonthScreen) -> [Tile] {
        screen.nodes.filter { $0.value.hasSuffix("sets logged") }.map { node in
            let words = node.value.split(separator: " ")
            return Tile(
                name: node.label, done: words.first.flatMap { Int($0) } ?? 0,
                of: words.dropFirst(2).first.flatMap { Int($0) } ?? 0, isOpen: node.isSelected)
        }
    }

    /// What changes when a set is logged: every tile's count and the ticks on the page.
    private func state(_ screen: MonthScreen) -> String {
        tiles(screen).map { "\($0.name)\($0.done)" }.joined()
            + "\(screen.nodes.count { $0.label.contains("Mark as not done") })"
            + (screen.nodes.last { $0.label.hasPrefix("Warm-up ") }?.label ?? "")
    }

    /// A sensible first weight for a lift Topset has none for.
    private func firstWeight(_ lift: String) -> String {
        let weights = [
            "Squat": "185", "Deadlift": "185", "Bench": "135", "Row": "115", "Press": "95", "Pulldown": "120",
            "Leg": "140", "Calf": "120", "Curl": "25", "Raise": "15", "Extension": "50",
        ]
        let isDumbbell = lift.contains("Dumbbell")
        if isDumbbell, lift.contains("Press") || lift.contains("Row") { return "50" }
        return weights.first { lift.contains($0.key) }?.value ?? "40"
    }

    /// Logs the open workout set by set. False when it got stuck, which is a problem of its own.
    @discardableResult
    func train(_ how: Training = Training()) -> Bool {
        var logged = 0
        var stuck = 0
        var stopped = false
        for _ in 0..<70 {
            let screen = look()
            let lifts = tiles(screen)
            let left = lifts.reduce(0) { $0 + $1.of - $1.done }
            if !lifts.isEmpty, left <= how.leaveSets { break }
            let open = lifts.first(where: \.isOpen)
            if let stop = how.at, !stopped, open?.name.hasPrefix(stop.lift) == true {
                stopped = true
                stop.run()
                continue
            }
            let isLast = open.map { $0.of - $0.done == 1 } ?? false
            logSet(screen, lift: open?.name ?? "", reps: isLast ? how.lastSetReps : nil)
            answerFirstRest(logged)
            let after = look()
            if state(after) == state(screen) {
                stuck += 1
                if stuck == 2 {
                    problem("logging a set of \(open?.name ?? "a lift") did nothing, twice", keeping: "stuck")
                    probe()
                }
                if stuck == 3 { app.swipeUp(velocity: .slow) }
                if stuck == 5 {
                    problem("gave up logging the workout", keeping: "gave-up")
                    return false
                }
            } else {
                stuck = 0
                logged += 1
                if logged == how.after?.sets { how.after?.run() }
                wait(minutes: 2.5)
            }
        }
        log("logged \(logged) sets")
        return true
    }

    /// The check did nothing twice: keeps the page, then whether its fields, its strip and the page itself answer.
    private func probe() {
        for name in ["Reps ", "Log "] {
            guard let node = look().nodes.first(where: { $0.kind == .button && $0.label.hasPrefix(name) }) else {
                log("no \(name)to tap")
                continue
            }
            tap(at: node.point)
            keep("stuck-tapped-\(TourCamera.slug(name))")
            Launch.settle(1)
            keep("stuck-after-\(TourCamera.slug(name))")
            tap("Hide keypad", within: 1, optional: true)
        }
        if let open = tiles(look()).first(where: { !$0.isOpen && $0.done < $0.of }) {
            tap(open.name, within: 1, optional: true)
            keep("stuck-other-lift")
        }
    }

    /// Waits for a workout just started to open, and logs how long it took: a screen held up by iOS shows here first.
    func waitForWorkout() {
        let start = Date()
        while look().button("Minimize") == nil, Date().timeIntervalSince(start) < 60 { Launch.settle(1) }
        log("workout open after \(Int(Date().timeIntervalSince(start))) s")
    }

    /// iOS asks about notifications at the first rest of all.
    private func answerFirstRest(_ logged: Int) {
        if day == 1, logged < 3 { answerSystem() }
    }

    /// Taps the next set's check, or types what it asks for and logs that.
    private func logSet(_ screen: MonthScreen, lift: String, reps: Int?) {
        if screen.button("Hide keypad") == nil {
            guard let check = screen.check else { return scrollDown() }
            let field = reps == nil ? nil : screen.nodes.first { $0.kind == .button && $0.label.hasPrefix("Reps ") }
            tap(at: (field ?? check).point)
            Launch.settle(0.9)
            if field != nil, let reps { type("\(reps)") }
        }
        // The weight first, where there is none to go by; then what else it asks for.
        for _ in 0..<3 {
            let now = look()
            guard now.button("Hide keypad") != nil else { return }
            if let log = now.keypadLog {
                tap(at: log.point)
                Launch.settle(0.9)
            } else {
                type(firstWeight(lift))
            }
        }
        if look().button("Hide keypad") != nil {
            keep("keypad-still-up")
            tap("Hide keypad", within: 1, optional: true)
        }
    }

    func type(_ digits: String) {
        for digit in digits {
            guard let key = look().key(digit) else { return log("no key \(digit)") }
            tap(at: key.point)
            Launch.settle(0.15)
        }
    }

    /// Picks how hard the last logged set was, where the page asks.
    func rate(_ key: String = "RPE 8") {
        guard tap("Add RPE", within: 2) else { return }
        keep("rpe-keys")
        tap(key, within: 2)
        tap("Save", within: 2, optional: true)
        tap("Hide keypad", within: 1, optional: true)
    }

    /// Opens the running workout from the bar above the tabs. False when no bar shows.
    @discardableResult
    func backToWorkout() -> Bool {
        let bar = look().nodes.last {
            $0.kind == .button
                && ($0.label.contains("Next ·") || $0.label.contains("Rest, then")
                    // Beside a shrunken tab bar it is the clock alone.
                    || $0.frame.minY > 700 && $0.label.wholeMatch(of: /[0-9:]+/) != nil)
        }
        guard let bar else { return false }
        tap(at: bar.point)
        Launch.settle(1.5)
        return true
    }

    /// Finishes, keeps the summary, and goes back to Today.
    func finish(_ how: Training = Training(), keeping: Bool = true) {
        finishWorkout(how, keeping: keeping)
        if keeping { keepPage("summary", screens: 4, back: false) }
        leaveSummary(keeping: keeping)
        Launch.settle(1.5)
        for name in ["Don’t Allow", "Not now", "Close"] where look().button(name) != nil {
            keep("asks-after-workout")
            tap(name, within: 1)
        }
        putAwayHealth()
    }

    /// Save workouts to Health comes up once, after the first workout, and has no button but Continue: a swipe down
    /// puts it away, as a lifter who isn't ready would.
    func putAwayHealth() {
        guard look().says("Topset saves") else { return }
        keep("health")
        let top = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.2))
        top.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.95)))
        Launch.settle(1)
    }

    /// Finishes, answering what it asks, and stops on the summary.
    func finishWorkout(_ how: Training = Training(), keeping: Bool = true) {
        if !tap("Finish workout", within: 1.5, optional: true) { tap("Finish") }
        Launch.settle(0.8)
        if look().button("Finish and save") != nil {
            if keeping { keep("finish-asks") }
            tap("Finish and save")
        }
        saved += 1
        Launch.settle(2)
        if how.addsRPE { rateFromSummary() }
    }

    /// Goes through the sets the summary's row says have no rating, one key each.
    private func rateFromSummary() {
        guard tap("Add RPE to", within: 3, below: true) else { return }
        keep("add-rpe")
        for _ in 0..<30 {
            Launch.settle(0.8)
            guard let key = look().button("RPE 8") else { break }
            tap(at: key.point)
        }
        keep("after-add-rpe")
    }

    /// The week's last workout leads to how the week went; any other goes back to Today.
    func leaveSummary(keeping: Bool) {
        if look().button("See your week") != nil {
            tap("See your week")
            Launch.settle(2)
            if keeping { keepPage("week", screens: 3, back: false) }
            tap("Close")
        } else {
            tap("Done")
        }
    }
}
