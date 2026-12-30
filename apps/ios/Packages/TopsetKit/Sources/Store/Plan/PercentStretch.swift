import Contracts
import Foundation
import Training

/// A stretch of a program's weeks a max holds still for: up to and including
/// each deload week, or 4 weeks at a time in a program with no lighter weeks.
/// A program that writes out its own percents climbs by them, so its max holds to the end.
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
            lighter.isEmpty && !plan.ramp && !plan.writesPercents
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

extension WeekDose {
    /// Whether the week has a percent of its own, for the lift or for any of its sets.
    fileprivate var writesPercent: Bool { pct != nil || bySet?.contains { $0.pct != nil } == true }
}

extension ProgramSpec {
    /// The lifts with a percent of a max, in the order the program has them.
    public var percentLifts: [String] {
        var seen = Set<String>()
        return days.flatMap(\.prescriptions).filter { $0.target.percent != nil }.map(\.exerciseID)
            .filter { seen.insert($0).inserted }
    }

    /// Whether a lift has its own percent in some weeks.
    var writesPercents: Bool {
        days.contains { $0.prescriptions.contains { $0.byWeek.contains(where: \.writesPercent) } }
    }

    /// The week of a stretch that asks the most of a lift: the last that isn't a deload, or the highest percent the
    /// program writes out.
    func heaviestWeek(of exerciseID: String, in stretch: PercentStretch) -> Int? {
        guard writesPercents else { return stretch.heaviest }
        return stretch.weeks.filter { !stretch.lighter.contains($0) }
            .max { (writtenPct(of: exerciseID, in: $0) ?? 0, $0) < (writtenPct(of: exerciseID, in: $1) ?? 0, $1) }
    }

    /// The highest percent a lift is written at in a week.
    private func writtenPct(of exerciseID: String, in week: Int) -> Double? {
        Written(exerciseID: exerciseID).pct(in: self, week: week)
    }

    /// A lift as the program writes it: on all its days, or in one slot alone.
    private struct Written {
        let exerciseID: String
        var slotKey: String?

        /// The highest percent it is written at in a week.
        func pct(in plan: ProgramSpec, week: Int) -> Double? {
            plan.days.flatMap(\.prescriptions)
                .filter { $0.exerciseID == exerciseID && (slotKey == nil || $0.slotKey == slotKey) }
                .compactMap { $0.inWeek(week).target.percent?.pct }.max()
        }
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
        percentWeeks(of: Written(exerciseID: exerciseID), in: week, maxLb: maxLb, gym: gym)
    }

    /// The same for one slot alone, whose day may be lighter than the lift's heaviest.
    func percentWeeks(of slot: Prescription, in week: Int, gym: GymInput) -> [PercentWeek] {
        percentWeeks(
            of: Written(exerciseID: slot.exerciseID, slotKey: slot.slotKey), in: week, maxLb: nil, gym: gym)
    }

    private func percentWeeks(of lift: Written, in week: Int, maxLb: Double?, gym: GymInput) -> [PercentWeek] {
        guard let heaviest = lift.pct(in: self, week: 0),
            let max = maxLb ?? self.maxLb(of: lift.exerciseID), let exercise = Catalog.exercise(lift.exerciseID),
            let stretch = PercentStretch.all(in: self).first(where: { $0.weeks.contains(week) })
        else { return [] }
        let slot = PercentSlot(pct: heaviest, reps: nil, amrapLast: false)
        return stretch.weeks.map { week in
            let pct =
                ramp && !writesPercents
                ? slot.week(.init(week: week, weeks: weeks, deloads: deload?.weeks ?? [])).pct
                : lift.pct(in: self, week: week) ?? heaviest
            return PercentWeek(
                week: week, pct: pct, loadLb: Self.load(pct: pct, maxLb: max, exercise: exercise, gym: gym),
                isLighter: stretch.lighter.contains(week))
        }
    }

    /// A percent of a max, rounded down to what the gym can load.
    public static func load(pct: Double, maxLb: Double, exercise: CatalogExercise, gym: GymInput) -> Double {
        Loads.snap(maxLb * pct / 100, loadingType: exercise.loadingType, gym: gym.forLift(exercise), mode: .down)
    }
}
