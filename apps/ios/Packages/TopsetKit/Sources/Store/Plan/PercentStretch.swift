import Contracts
import Foundation
import Training

/// A stretch of a program's weeks a max holds still for: up to and including
/// each deload week, or 4 weeks at a time in a program with no lighter weeks.
public struct PercentStretch: Hashable, Sendable {
    public let weeks: ClosedRange<Int>
    /// The last week that isn't a deload, which asks for the most; nil when all of them are.
    public let heaviest: Int?
    let lighter: Set<Int>

    /// How many weeks a max holds with nothing else to mark the end.
    static let length = 4

    static func all(in plan: ProgramSpec) -> [PercentStretch] {
        let lighter = Set(plan.deload?.weeks ?? []).filter { (1...plan.weeks).contains($0) }
        let marks =
            lighter.isEmpty && !plan.ramp
            ? Array(stride(from: length, through: plan.weeks, by: length)) : lighter.sorted()
        var first = 1
        return (marks + [plan.weeks]).compactMap { last in
            guard last >= first else { return nil }
            defer { first = last + 1 }
            let weeks = first...last
            return PercentStretch(
                weeks: weeks, heaviest: weeks.last { !lighter.contains($0) }, lighter: lighter.intersection(weeks))
        }
    }
}

extension LoadTarget {
    /// A percent of the lifter's max, and that max once it is set.
    public var percent: (pct: Double, maxLb: Double?)? {
        if case .percentOfE1RM(let pct, let max) = self { return (pct, max) }
        return nil
    }
}

extension ProgramSpec {
    /// The lifts with a percent of a max, in the order the program has them.
    public var percentLifts: [String] {
        var seen = Set<String>()
        return days.flatMap(\.prescriptions).filter { $0.target.percent != nil }.map(\.exerciseID)
            .filter { seen.insert($0).inserted }
    }

    /// The max a lift's percents are of; nil until one is set.
    public func maxLb(of exerciseID: String) -> Double? {
        days.lazy.flatMap(\.prescriptions).filter { $0.exerciseID == exerciseID }
            .compactMap { $0.target.percent?.maxLb }.first
    }

    /// The same plan with a lift's percents taken from another max, on every day.
    public func settingMax(_ maxLb: Double, of exerciseID: String) -> ProgramSpec {
        var plan = self
        for day in plan.days.indices {
            for slot in plan.days[day].prescriptions.indices
            where plan.days[day].prescriptions[slot].exerciseID == exerciseID {
                guard let percent = plan.days[day].prescriptions[slot].target.percent else { continue }
                plan.days[day].prescriptions[slot].target = .percentOfE1RM(percent.pct, maxLb: maxLb)
            }
        }
        return plan
    }

    /// The maxes set so far, by lift.
    public var maxes: [String: Double] {
        Dictionary(uniqueKeysWithValues: percentLifts.compactMap { lift in maxLb(of: lift).map { (lift, $0) } })
    }

    /// One week of a stretch for a lift: its percent and the weight that makes.
    public struct PercentWeek: Hashable, Sendable, Identifiable {
        public let week: Int
        public let pct: Double
        public let loadLb: Double
        /// The easy week the program has written in.
        public let isLighter: Bool
        public var id: Int { week }
    }

    /// A lift's weights over the stretch of weeks `week` is in, from its
    /// heaviest day, at `maxLb` or the plan's own max; empty with no max.
    public func percentWeeks(of exerciseID: String, in week: Int, maxLb: Double? = nil, gym: GymInput) -> [PercentWeek]
    {
        let slots = days.flatMap(\.prescriptions).filter { $0.exerciseID == exerciseID }
        guard let heaviest = slots.compactMap({ $0.target.percent?.pct }).max(),
            let max = maxLb ?? self.maxLb(of: exerciseID), let exercise = Catalog.exercise(exerciseID),
            let stretch = PercentStretch.all(in: self).first(where: { $0.weeks.contains(week) })
        else { return [] }
        let slot = PercentSlot(pct: heaviest, reps: nil, amrapLast: false)
        return stretch.weeks.map { week in
            let pct = ramp ? slot.week(.init(week: week, weeks: weeks, deloads: deload?.weeks ?? [])).pct : heaviest
            return PercentWeek(
                week: week, pct: pct, loadLb: Self.load(pct: pct, maxLb: max, exercise: exercise, gym: gym),
                isLighter: stretch.lighter.contains(week))
        }
    }

    /// A percent of a max, rounded down to what the gym can load.
    public static func load(pct: Double, maxLb: Double, exercise: CatalogExercise, gym: GymInput) -> Double {
        Loads.snap(maxLb * pct / 100, loadingType: exercise.loadingType, gym: gym, mode: .down)
    }
}
