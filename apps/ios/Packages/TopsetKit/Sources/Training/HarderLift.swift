// A lift never opens lighter than a harder version of it shows the lifter can
// do, ported from packages/training/src/progression/harderLift.ts: a push
// press, which the legs help, starts no lighter than the strict overhead
// press. Shared fixture: harder-lift.json.

public enum HarderLift {
    /// Each lift's harder versions: the same movement and equipment with less
    /// help, a longer pause or a worse angle.
    public static let of: [String: [String]] = [
        "push-press": ["overhead-press"],
        "dumbbell-push-press": ["standing-dumbbell-shoulder-press"],
        "barbell-bench-press": ["incline-barbell-bench-press", "paused-bench-press"],
        "dumbbell-bench-press": ["incline-dumbbell-bench-press"],
        "back-squat": ["front-squat", "paused-back-squat"],
        "deadlift": ["paused-deadlift", "deficit-deadlift"],
    ]

    /// How long a harder lift's last session says what the lifter can do now.
    static let freshDays = 28

    /// A harder lift's last session.
    public struct Done: Sendable {
        public var name: String
        public var localDate: String
        public var sets: [SetInput]

        public init(name: String, localDate: String, sets: [SetInput]) {
            self.name = name
            self.localDate = localDate
            self.sets = sets
        }
    }

    /// What the lift is being opened for: today's reps and effort, the day and the gym's weights.
    public struct Day: Sendable {
        public var target: RangeFit.Target
        public var today: String
        public var kit: InSession.Kit

        public init(target: RangeFit.Target, today: String, kit: InSession.Kit) {
            self.target = target
            self.today = today
            self.kit = kit
        }
    }

    public struct Start: Codable, Hashable, Sendable {
        public struct Lifted: Codable, Hashable, Sendable {
            public var loadLb: Double
            public var reps: Int
        }

        public var loadLb: Double
        /// House voice, at most 80 characters.
        public var because: String
        /// The harder lift and its set the load comes from.
        public var name: String
        public var from: Lifted

        /// The same, short enough for Today: "From your Overhead Press, 115 × 7".
        public var short: String { "From your \(name), \(loadText(from.loadLb)) × \(from.reps)" }
    }

    /// The load one harder lift's last session is good for today: every rep of
    /// the range, and never more than was lifted.
    private static func start(from lift: Done, on day: Day) -> Start? {
        let rir = 10 - day.target.rpeMax
        let reps = Int(day.target.reps.max)
        guard let best = RangeFit.bestSet(lift.sets, aimToFailure: Double(reps) + rir),
            LocalDay.daysBetween(lift.localDate, day.today) <= freshDays
        else { return nil }
        let aim = min(best.set.loadLb, E1RM.loadForReps(e1rmLb: best.e1rmLb, reps: reps, rir: rir))
        let load = Loads.snap(aim, loadingType: day.kit.loadingType, gym: day.kit.gym, mode: .down)
        let did = "\(loadText(best.set.loadLb)) × \(best.set.reps)"
        return Start(
            loadLb: load, because: clip("\(lift.name) is harder and you did \(did). Start at \(loadText(load))."),
            name: lift.name, from: Start.Lifted(loadLb: best.set.loadLb, reps: best.set.reps))
    }

    /// The heavier load a lift opens at because a harder version of it was
    /// lifted for as much in the last 4 weeks, or nil when its own load is
    /// already as heavy. The most any harder lift gives wins. Once the lift has
    /// been tried at that load, its own sets decide, so a load that proved too
    /// heavy never comes back.
    /// - Parameter tried: the heaviest load of each of its own recent sessions, read only when there is a heavier start.
    public static func start(
        over loadLb: Double?, harder: [Done], on day: Day, tried: () -> [Double]
    ) -> Start? {
        var most: Start?
        for lift in harder {
            guard let next = start(from: lift, on: day) else { continue }
            if next.loadLb > most?.loadLb ?? 0 { most = next }
        }
        guard let most, most.loadLb > loadLb ?? 0, !tried().contains(where: { $0 >= most.loadLb }) else { return nil }
        return most
    }
}
