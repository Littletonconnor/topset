// What the coach's read is worked out from: each lift's sessions, effort and
// rest, each muscle's weekly sets, body weight, sleep, cardio and the lifter's
// limits. A number the lifter never logged is nil or empty, and the read says nothing
// about it. Ported from packages/training/src/coachInput.ts.

public struct CoachInput: Codable, Hashable, Sendable {
    /// A lift's best of one session, as its estimated max and the set it came from.
    public struct Point: Codable, Hashable, Sendable {
        public var localDate: String
        public var e1rmLb: Double
        public var set: GoalSet

        public init(localDate: String, e1rmLb: Double, set: GoalSet) {
            self.localDate = localDate
            self.e1rmLb = e1rmLb
            self.set = set
        }
    }

    /// One of the program's lifts.
    public struct Lift: Codable, Hashable, Sendable {
        public var slotKey: String
        public var exerciseId: String
        public var group: MuscleGroup?
        public var compound: Bool
        /// Sessions in any order, lighter weeks left out.
        public var points: [Point]
        /// RPE of each rated working set in the last two weeks.
        public var rpes: [Double]
        /// Seconds between one working set and the next, over the same two weeks.
        public var restsS: [Double]
        /// The program lets its sets stop with 3 or more left, so it can ask for more.
        public var easy: Bool

        public init(
            slotKey: String, exerciseId: String, group: MuscleGroup?, compound: Bool, points: [Point], rpes: [Double],
            restsS: [Double], easy: Bool
        ) {
            self.slotKey = slotKey
            self.exerciseId = exerciseId
            self.group = group
            self.compound = compound
            self.points = points
            self.rpes = rpes
            self.restsS = restsS
            self.easy = easy
        }
    }

    public struct Limit: Codable, Hashable, Sendable {
        public var slotKey: String
        public var exerciseId: String
        /// The lifter's own words: "Left shoulder".
        public var area: String

        public init(slotKey: String, exerciseId: String, area: String) {
            self.slotKey = slotKey
            self.exerciseId = exerciseId
            self.area = area
        }
    }

    public struct Weight: Codable, Hashable, Sendable {
        public var nowLb: Double
        /// The 7-day average against the one 4 weeks before.
        public var changeLb: Double

        public init(nowLb: Double, changeLb: Double) {
            self.nowLb = nowLb
            self.changeLb = changeLb
        }
    }

    /// One night's sleep, by the day the lifter woke up.
    public struct Night: Codable, Hashable, Sendable {
        public var localDate: String
        public var minutes: Double

        public init(localDate: String, minutes: Double) {
            self.localDate = localDate
            self.minutes = minutes
        }
    }

    /// One piece of cardio, walks aside.
    public struct Cardio: Codable, Hashable, Sendable {
        public var localDate: String
        /// Its distance or its time: the same measure for every one.
        public var amount: Double

        public init(localDate: String, amount: Double) {
            self.localDate = localDate
            self.amount = amount
        }
    }

    public var goal: Goal
    /// The finished week's last day.
    public var weekEnd: String
    /// Lifts in the program that a limit points away from.
    public var limits: [Limit] = []
    /// Muscles the lifter wants to bring up that no lift trains directly.
    public var missed: [Muscle] = []
    /// Jobs no lift in the program does, most useful first; empty for a program that leaves them out on purpose.
    public var gaps: [MuscleJob] = []
    /// Groups the lifter wants to bring up.
    public var focus: [MuscleGroup] = []
    public var weight: Weight?
    public var losingOnPurpose = false
    /// Nights and cardio of the last six weeks, in any order; empty when nothing recorded them.
    public var nights: [Night] = []
    public var cardio: [Cardio] = []
    public var lifts: [Lift] = []
    public var muscles: [CheckInInput.Muscle] = []
    /// Per lift, this week's rating minus the rating at the same load × reps before.
    public var ratingShifts: [Double] = []
    /// Training weeks left after this one.
    public var weeksLeft = 0
    /// Groups given a fix in the last two weeks: it gets time to work first.
    public var waiting: [MuscleGroup] = []
    /// Keys the lifter turned down for good.
    public var declined: [String] = []

    public init(goal: Goal, weekEnd: String) {
        self.goal = goal
        self.weekEnd = weekEnd
    }
}

extension CoachInput {
    /// The program's lifts, each once however many days have it.
    var eachLift: [Lift] {
        var seen: Set<String> = []
        return lifts.filter { seen.insert($0.exerciseId).inserted }
    }
}

/// A lift with no new best for a while.
struct StuckLift: Hashable, Sendable {
    /// How far back a lift's best is looked for.
    static let windowDays = 42
    /// Weeks without a new best before a lift is stuck.
    static let minWeeks = 3
    /// A lift needs this many sessions in the window, and its last this recent.
    static let minSessions = 3
    static let recentDays = 14
    /// Estimated maxes this close count as the same.
    static let sameLb = 0.05

    var lift: CoachInput.Lift
    var weeks: Int
    /// The set nothing since has beaten.
    var set: GoalSet

    /// Nil when there are too few sessions to judge the lift; `.some(nil)` when it is climbing.
    static func read(_ lift: CoachInput.Lift, weekEnd: String) -> StuckLift?? {
        let from = LocalDay.adding(-windowDays, to: weekEnd)
        let points = lift.points.filter { $0.localDate > from && $0.localDate <= weekEnd }
            .sorted { $0.localDate < $1.localDate }
        guard points.count >= minSessions, let last = points.last,
            LocalDay.daysBetween(last.localDate, weekEnd) < recentDays, let top = points.map(\.e1rmLb).max(),
            let best = points.first(where: { $0.e1rmLb >= top - sameLb })
        else { return nil }
        // The week the best was set counts: three Mondays at the same weight are three weeks.
        let weeks = LocalDay.daysBetween(best.localDate, last.localDate) / 7 + 1
        return .some(weeks >= minWeeks ? StuckLift(lift: lift, weeks: weeks, set: best.set) : nil)
    }
}
