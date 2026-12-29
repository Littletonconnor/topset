import Foundation
import Training

/// One finished month or year of the lifter's own training, built on the phone from
/// what they logged: days trained against the period before, days in each of its weeks
/// or months, new bests, and the lifts whose est. max moved most.
/// Needs no account, no friends and no AI.
public struct TrainingRecap: Hashable, Sendable {
    /// A lift whose best est. max beat the one it is compared with: a month's
    /// against the 3 months before, a year's against the lift's first 4 weeks in it.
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

    /// One week of a month or one month of a year, and the days trained in it.
    public struct Part: Hashable, Sendable {
        /// The first of its days inside the period.
        public var start: Date
        public var days: Int
        /// Those with a new best.
        public var best: Int

        public init(start: Date, days: Int, best: Int = 0) {
            self.start = start
            self.days = days
            self.best = best
        }
    }

    public var period: RecapPeriod
    public var days: Int
    /// Days trained the month or year before, for "3 more than October".
    public var daysBefore: Int
    /// The month's weeks or the year's months, in order.
    public var parts: [Part]
    public var workouts: Int
    public var newBests: Int
    /// Up to three, most moved first.
    public var lifts: [Lift]

    public var isEmpty: Bool { workouts == 0 }

    public init(
        period: RecapPeriod, days: Int, daysBefore: Int, parts: [Part], workouts: Int, newBests: Int,
        lifts: [Lift]
    ) {
        self.period = period
        self.days = days
        self.daysBefore = daysBefore
        self.parts = parts
        self.workouts = workouts
        self.newBests = newBests
        self.lifts = lifts
    }

    /// Lifts shown at most.
    static let liftLimit = 3

    /// The period split into its weeks, Monday first, or its months, each with its days trained.
    /// - Parameters:
    ///   - trainedOn: "2026-11-03" for each day trained in the period.
    ///   - bestOn: those with a new best.
    static func parts(
        of period: RecapPeriod, trainedOn: Set<String>, bestOn: Set<String> = [], calendar: Calendar = .iso
    ) -> [Part] {
        let whole = period.interval(calendar: calendar)
        let unit: Calendar.Component =
            switch period {
            case .month: .weekOfYear
            case .year: .month
            }
        var parts: [Part] = []
        var start = whole.start
        while start < whole.end, let next = calendar.dateInterval(of: unit, for: start)?.end, next > start {
            let from = LocalDate.string(for: start, calendar: calendar)
            let until = LocalDate.string(for: min(next, whole.end), calendar: calendar)
            let isIn: (String) -> Bool = { $0 >= from && $0 < until }
            parts.append(Part(start: start, days: trainedOn.count(where: isIn), best: bestOn.count(where: isIn)))
            start = next
        }
        return parts
    }

    /// What a lift's best in the period is measured against.
    enum Baseline: Hashable, Sendable {
        /// Its best from this day, "2026-08-02", up to the period: a month's.
        case since(String)
        /// Its best in the first 4 weeks it was trained in the period: a year's.
        case firstWeeks
    }

    /// Days in "its first 4 weeks", for a year's lifts.
    static let firstWeeksDays = 28

    /// New bests in the period and the lifts that moved, from each lift's days,
    /// those before the period included. A new best is a day whose est. max
    /// beats every earlier day of that lift; a lift's first day never is one.
    /// - Parameter from: the period's first day, "2026-11-01".
    static func progress(_ days: [Day], from: String, against baseline: Baseline) -> (newBests: Int, lifts: [Lift]) {
        var newBests = 0
        var lifts: [Lift] = []
        for (id, ofLift) in Dictionary(grouping: days, by: \.exerciseID) {
            guard let exercise = Catalog.exercise(id) else { continue }
            let bests = Self.bests(ofLift, of: exercise)
            newBests += Self.newBests(bests, from: from).count
            guard let gain = Self.gain(bests, from: from, against: baseline) else { continue }
            let percent = Int(((gain.to / gain.from - 1) * 100).rounded())
            if percent >= 1 {
                lifts.append(
                    Lift(exerciseID: id, name: exercise.name, fromLb: gain.from, toLb: gain.to, percent: percent))
            }
        }
        let ordered = lifts.sorted { ($0.percent, $1.name) > ($1.percent, $0.name) }
        return (newBests, Array(ordered.prefix(liftLimit)))
    }

    /// The lifts with a new best on each day of a period, by the day.
    static func bestsByDay(_ days: [Day], from: String) -> [String: Set<String>] {
        var found: [String: Set<String>] = [:]
        for (id, ofLift) in Dictionary(grouping: days, by: \.exerciseID) {
            guard let exercise = Catalog.exercise(id) else { continue }
            for day in newBests(bests(ofLift, of: exercise), from: from) { found[day, default: []].insert(id) }
        }
        return found
    }

    private static func bests(_ days: [Day], of exercise: CatalogExercise) -> [DayBest] {
        days.sorted { $0.localDate < $1.localDate }.compactMap { day in
            E1RM.best(day.sets, tracking: exercise.tracking, loadingType: exercise.loadingType)
                .map { DayBest(localDate: day.localDate, e1rmLb: $0.e1rmLb) }
        }
    }

    /// The days that beat every earlier one of the lift.
    private static func newBests(_ bests: [DayBest], from: String) -> [String] {
        var top: Double?
        return bests.compactMap { best in
            let isNew = best.localDate >= from && top.map { best.e1rmLb > $0 } == true
            top = max(top ?? best.e1rmLb, best.e1rmLb)
            return isNew ? best.localDate : nil
        }
    }

    /// A lift's best est. max on one day.
    private struct DayBest {
        let localDate: String
        let e1rmLb: Double
    }

    /// The est. max a lift started from and its best since; nil without both.
    private static func gain(
        _ bests: [DayBest], from: String, against baseline: Baseline
    ) -> (from: Double, to: Double)? {
        let inPeriod = bests.filter { $0.localDate >= from }
        let before: [DayBest]
        let during: [DayBest]
        switch baseline {
        case .since(let since):
            before = bests.filter { $0.localDate >= since && $0.localDate < from }
            during = inPeriod
        case .firstWeeks:
            guard let first = inPeriod.first.flatMap({ LocalDate.date(from: $0.localDate, calendar: .iso) }),
                let after = Calendar.iso.date(byAdding: .day, value: firstWeeksDays, to: first)
            else { return nil }
            let until = LocalDate.string(for: after, calendar: .iso)
            before = inPeriod.filter { $0.localDate < until }
            during = inPeriod.filter { $0.localDate >= until }
        }
        guard let start = before.map(\.e1rmLb).max(), start > 0, let end = during.map(\.e1rmLb).max() else {
            return nil
        }
        return (start, end)
    }
}
