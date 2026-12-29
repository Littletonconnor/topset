import Foundation
import Store

/// A lift's workouts as loading pins: one each while there are few, then one for each week, month, 3 months or year, so
/// there are never more than a page has room for. Plain values, so every state from one workout to years is tested
/// without a screen.
nonisolated struct LiftPins: Equatable, Sendable {
    /// What one pin stands for.
    nonisolated enum Each: Sendable {
        case workout, week, month, quarter, year
    }

    nonisolated struct Pin: Equatable, Identifiable, Sendable {
        /// Its place, from 0.
        let id: Int
        /// The first moment it stands for.
        let start: Date
        /// Its workouts, oldest first; none on a bare pin.
        let dots: [LiftDots.Dot]
        /// The workout its height comes from: the best of them, a far lighter one only when it is all there is.
        let best: LiftDots.Dot?
        /// How far it beat every pin before it, in the lifter's unit; 0 for the first, and for one that didn't.
        let added: Double
    }

    /// More pins than this leave no room for a plate.
    static let most = 12
    /// Up to here every workout has a pin of its own.
    private static let few = 8

    let measure: LiftMeasure
    let each: Each
    let pins: [Pin]
    /// What the tallest pin stands for.
    let tallest: Double
    /// What one plate stands for: a round number that keeps the tallest stack to a couple of dozen.
    let plate: Double

    init(
        _ lift: LiftDots, over period: ExerciseScreen.Period, now: Date = .now, calendar: Calendar = .iso
    ) {
        measure = lift.measure
        let last = max(now, lift.dates?.upperBound ?? now)
        each = Self.each(lift, over: period, to: last, calendar)
        let starts = Self.starts(each, lift, to: last, calendar)
        let groups = Self.groups(lift.dots, starts: starts, isEach: each == .workout)
        var top: Double?
        var pins: [Pin] = []
        for (place, dots) in groups.enumerated() {
            let steady = dots.filter { !$0.isLight }
            let best = (steady.isEmpty ? dots : steady).max { lift.measure.beats($1.value, $0.value) }
            var added = 0.0
            // Less help is a shorter stack, so nothing went on top of it.
            if let best, !best.isLight, !lift.measure.lessIsBetter {
                if let top { added = max(best.value - top, 0) }
                top = max(top ?? best.value, best.value)
            }
            pins.append(Pin(id: place, start: starts[place], dots: dots, best: best, added: added))
        }
        self.pins = pins
        let measure = lift.measure
        tallest = pins.compactMap { $0.best.map { Self.height($0, measure) } }.max() ?? 0
        plate = Self.plate(tallest, measure)
    }

    /// How much a workout's stack stands for.
    static func height(_ dot: LiftDots.Dot, _ measure: LiftMeasure) -> Double {
        // A friend's first workout is 100, so the others stand as far from it as they are.
        measure == .gain ? 100 + dot.value : dot.value
    }

    // MARK: Grouping

    private static func each(
        _ lift: LiftDots, over period: ExerciseScreen.Period, to last: Date, _ calendar: Calendar
    ) -> Each {
        if lift.dots.count <= (period == .month ? most : few) { return .workout }
        if period == .month { return .week }
        return [.month, .quarter].first { starts($0, lift, to: last, calendar).count <= most } ?? .year
    }

    /// Where each pin starts, from the first workout's up to today's.
    private static func starts(_ each: Each, _ lift: LiftDots, to last: Date, _ calendar: Calendar) -> [Date] {
        guard let first = lift.dates?.lowerBound else { return [] }
        let (component, value): (Calendar.Component, Int)
        switch each {
        case .workout: return lift.dots.map(\.date)
        case .week: (component, value) = (.weekOfYear, 1)
        case .month: (component, value) = (.month, 1)
        case .quarter: (component, value) = (.month, 3)
        case .year: (component, value) = (.year, 1)
        }
        var next = calendar.dateInterval(of: component, for: first)?.start ?? first
        if each == .quarter {
            let into = (calendar.component(.month, from: next) - 1) % 3
            next = calendar.date(byAdding: .month, value: -into, to: next) ?? next
        }
        var starts: [Date] = []
        while next <= last {
            starts.append(next)
            guard let after = calendar.date(byAdding: component, value: value, to: next), after > next else { break }
            next = after
        }
        return each == .year ? starts.suffix(most) : starts
    }

    private static func groups(_ dots: [LiftDots.Dot], starts: [Date], isEach: Bool) -> [[LiftDots.Dot]] {
        if isEach { return dots.map { [$0] } }
        var groups = Array(repeating: [LiftDots.Dot](), count: starts.count)
        var place = 0
        for dot in dots {
            while place + 1 < starts.count, starts[place + 1] <= dot.date { place += 1 }
            if let first = starts.first, dot.date >= first { groups[place].append(dot) }
        }
        return groups
    }

    // MARK: Plates

    private static let stack = 22.0

    private static func plate(_ tallest: Double, _ measure: LiftMeasure) -> Double {
        let least = tallest / stack
        switch measure {
        case .reps where least <= 1: return 1
        case .hold where least <= 60: return [5, 10, 15, 30, 60].first { $0 >= least } ?? 60
        default:
            guard least > 0 else { return 1 }
            let size = pow(10, floor(log10(least)))
            return ([1, 2, 2.5, 5].first { $0 * size >= least } ?? 10) * size
        }
    }
}
