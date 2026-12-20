import Foundation
import Training

/// One finished month of the lifter's own training, built on the phone from
/// what they logged (RFC 0030, part 8): days trained against the month
/// before, workouts and sets, new bests, and the lifts whose est. max moved most.
/// Needs no account, no friends and no AI.
public struct MonthRecap: Hashable, Sendable {
    /// A lift whose best est. max this month beat its best of the 3 months before.
    public struct Lift: Hashable, Sendable, Identifiable {
        public var exerciseID: String
        public var name: String
        public var fromLb: Double
        public var toLb: Double
        /// Whole percent up, at least 1.
        public var percent: Int
        public var id: String { exerciseID }

        public init(exerciseID: String, name: String, fromLb: Double, toLb: Double, percent: Int) {
            self.exerciseID = exerciseID
            self.name = name
            self.fromLb = fromLb
            self.toLb = toLb
            self.percent = percent
        }
    }

    /// One lift's logged working sets on one day, the recap's only input.
    public struct Day: Hashable, Sendable {
        public var exerciseID: String
        public var localDate: String
        public var sets: [SetInput]

        public init(exerciseID: String, localDate: String, sets: [SetInput]) {
            self.exerciseID = exerciseID
            self.localDate = localDate
            self.sets = sets
        }
    }

    /// The month's first day.
    public var month: Date
    public var days: Int
    /// Days trained the month before, for "3 more than October".
    public var daysBefore: Int
    public var workouts: Int
    public var sets: Int
    public var newBests: Int
    /// Up to three, most moved first.
    public var lifts: [Lift]

    public var isEmpty: Bool { workouts == 0 }

    public init(
        month: Date, days: Int, daysBefore: Int, workouts: Int, sets: Int, newBests: Int, lifts: [Lift]
    ) {
        self.month = month
        self.days = days
        self.daysBefore = daysBefore
        self.workouts = workouts
        self.sets = sets
        self.newBests = newBests
        self.lifts = lifts
    }

    /// Lifts shown at most.
    static let liftLimit = 3

    /// New bests in the month and the lifts that moved, from each lift's days,
    /// those before the month included. A new best is a day whose est. max
    /// beats every earlier day of that lift; a lift's first day never is one.
    /// - Parameters:
    ///   - from: the month's first day, "2026-11-01".
    ///   - since: where "the 3 months before" starts, "2026-08-02".
    static func progress(_ days: [Day], from: String, since: String) -> (newBests: Int, lifts: [Lift]) {
        var newBests = 0
        var lifts: [Lift] = []
        for (id, ofLift) in Dictionary(grouping: days, by: \.exerciseID) {
            guard let exercise = Catalog.exercise(id) else { continue }
            let bests = ofLift.sorted { $0.localDate < $1.localDate }.compactMap { day -> (String, Double)? in
                E1RM.best(day.sets, tracking: exercise.tracking, loadingType: exercise.loadingType)
                    .map { (day.localDate, $0.e1rmLb) }
            }
            var top: Double?
            for (date, e1rm) in bests {
                if date >= from, let earlier = top, e1rm > earlier { newBests += 1 }
                top = max(top ?? e1rm, e1rm)
            }
            let before = bests.filter { $0.0 >= since && $0.0 < from }.map(\.1).max()
            let during = bests.filter { $0.0 >= from }.map(\.1).max()
            if let before, let during, before > 0 {
                let percent = Int(((during / before - 1) * 100).rounded())
                if percent >= 1 {
                    lifts.append(
                        Lift(exerciseID: id, name: exercise.name, fromLb: before, toLb: during, percent: percent))
                }
            }
        }
        let ordered = lifts.sorted { ($0.percent, $1.name) > ($1.percent, $0.name) }
        return (newBests, Array(ordered.prefix(liftLimit)))
    }
}
