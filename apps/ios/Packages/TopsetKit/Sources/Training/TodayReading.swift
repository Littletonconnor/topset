// Today's reading, ported from packages/training/src/progression/todayReading.ts:
// what the first working set of each lift says about the lifter today. A
// day that reads light on its first two lifts starts later lifts of the same
// muscles lighter, and a top set's back-offs follow today's top set. Shared
// fixture: today-reading.json.

public enum TodayReading {
    /// Both of the first two readings this far under, or further, make a light day.
    public static let lightDay = -0.05
    /// Later lifts of the same muscles start this much lighter on a light day.
    public static let lightDayDrop = 0.05
    static let openEndedRpe = 6.0
    static let maxReps = 12

    /// One lift as the day reads it: its primary muscle groups and its reading.
    public struct Lift: Codable, Hashable, Sendable {
        public var groups: [String]
        public var reading: Double?

        public init(groups: [String], reading: Double?) {
            self.groups = groups
            self.reading = reading
        }
    }

    /// What the first two read lifts say about today.
    public struct Day: Codable, Hashable, Sendable {
        public var light: Bool
        public var reading: Double?
        public var groups: [String]

        public init(light: Bool, reading: Double?, groups: [String]) {
            self.light = light
            self.reading = reading
            self.groups = groups
        }

        public static let unread = Day(light: false, reading: nil, groups: [])
    }

    /// A top set's back-offs: its rep range and RPE, how much lighter, and the rating offset.
    public struct BackOffPlan: Codable, Hashable, Sendable {
        public var reps: Bounds
        public var rpe: Bounds?
        public var pct: Double
        public var ratingOffset: Double?

        public init(reps: Bounds, rpe: Bounds?, pct: Double, ratingOffset: Double? = nil) {
            self.reps = reps
            self.rpe = rpe
            self.pct = pct
            self.ratingOffset = ratingOffset
        }
    }

    private static func round3(_ value: Double) -> Double { (value * 1000).rounded() / 1000 }

    /// One lift's reading: the first working set's e1RM, read through the
    /// rating offset, as a share over (+) or under (−) the lift's estimate.
    /// Nil when unrated, RPE 6 or lower, over 12 reps, or no estimate.
    public static func liftReading(_ set: InSession.Rated, e1rmLb: Double?, offset: Double = 0) -> Double? {
        guard let e1rmLb, e1rmLb > 0, set.loadLb > 0, let rpe = set.rpe, rpe > openEndedRpe,
            set.reps >= 1, set.reps <= maxReps
        else { return nil }
        let today = E1RM.epley(
            loadLb: set.loadLb, reps: set.reps, rir: 10 - RatingOffset.corrected(rpe, applied: offset))
        return round3(today / e1rmLb - 1)
    }

    /// The day from its lifts in the order they were done: the first two that read decide it.
    public static func day(_ lifts: [Lift]) -> Day {
        let read = lifts.filter { $0.reading != nil }.prefix(2)
        guard read.count == 2, let first = read.first?.reading, let second = read.last?.reading else { return .unread }
        let groups = Array(Set(read.flatMap(\.groups))).sorted()
        return Day(
            light: first <= lightDay && second <= lightDay, reading: round3((first + second) / 2), groups: groups)
    }

    /// Where a later lift starts today: 5% lighter, rounded down, when the
    /// day reads light and it trains a muscle the first two lifts did. Never
    /// on an assisted lift, and never a big kit step down.
    public static func start(plannedLb: Double, groups: [String], day: Day, kit: InSession.Kit) -> InSession.Load {
        let hold = InSession.Load(loadLb: plannedLb, because: nil)
        guard day.light, let reading = day.reading, groups.contains(where: day.groups.contains), !kit.assisted,
            plannedLb > 0,
            let lighter = Loads.lighter(plannedLb, by: lightDayDrop, loadingType: kit.loadingType, gym: kit.gym)
        else { return hold }
        let pct = Int((-reading * 100).rounded())
        return InSession.Load(
            loadLb: lighter, because: clip("First lifts read \(pct)% light today. Starting at \(loadText(lighter))."))
    }

    /// Back-off sets from today's top set, `pct` percent lighter, rounded to
    /// the nearest load the gym can make. A top set on target counts as is;
    /// one off target is read as an e1RM and turned back into the load that
    /// would have been on target.
    public static func backOffLoad(top: InSession.Rated, plan: BackOffPlan, kit: InSession.Kit) -> Double {
        Loads.snap(topEquivalent(top, plan) * (100 - plan.pct) / 100, loadingType: kit.loadingType, gym: kit.gym)
    }

    private static func topEquivalent(_ top: InSession.Rated, _ plan: BackOffPlan) -> Double {
        guard let logged = top.rpe, let target = plan.rpe else { return top.loadLb }
        let rpe = RatingOffset.corrected(logged, applied: plan.ratingOffset ?? 0)
        guard rpe > openEndedRpe else { return top.loadLb }
        let reps = max(Int(plan.reps.min), min(Int(plan.reps.max), top.reps))
        if reps == top.reps, rpe >= target.min, rpe <= target.max { return top.loadLb }
        let e1rm = E1RM.epley(loadLb: top.loadLb, reps: top.reps, rir: 10 - rpe)
        return E1RM.loadForReps(e1rmLb: e1rm, reps: reps, rir: 10 - target.max)
    }

    /// "Back-offs from today's top set: 205.", or nil when they stay where they are.
    public static func backOffs(currentLb: Double, nextLb: Double) -> InSession.Load? {
        guard nextLb != currentLb, nextLb > 0 else { return nil }
        return InSession.Load(loadLb: nextLb, because: clip("Back-offs from today's top set: \(loadText(nextLb))."))
    }
}
