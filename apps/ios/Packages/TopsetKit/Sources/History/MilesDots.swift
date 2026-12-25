import Foundation
import Store
import Training

/// The days out on the miles chart: a dot for the runs and a dot for the walks
/// of each, over dates that start at the first one, so a lifter who has just
/// started never sees months of nothing. Worked out once per load off the main actor.
nonisolated struct MilesDots: Sendable {
    struct Dot: Identifiable, Hashable, Sendable {
        let id: String
        /// Noon of its day, over the day's label.
        let date: Date
        /// In miles or kilometres.
        let distance: Double
        let isWalk: Bool
    }

    /// The fewest days across, so a first week's dots don't crowd one edge.
    static let fewestDays = 5
    /// Up to this many days across, each one is named.
    static let named = 7

    /// Each day out, oldest first.
    let days: [RunDay]
    let dots: [Dot]
    /// Whole days: the start of the first to the end of today.
    let dates: ClosedRange<Date>
    let axis: MilesAxis

    /// Few enough to write each distance over its dot.
    var isFew: Bool { dots.count <= 8 && dayCount <= 14 }
    var hasBoth: Bool { dots.contains(where: \.isWalk) && dots.contains { !$0.isWalk } }
    var dayCount: Int { Int((dates.upperBound.timeIntervalSince(dates.lowerBound) / 86_400).rounded()) }

    /// - Parameters:
    ///   - days: every day out, in any order.
    ///   - first: the oldest day the chart may show, "2026-10-05".
    init(_ days: [RunDay], unit: RunUnit, first: String, today: String, calendar: Calendar = .current) {
        self.days = days.filter { $0.id >= first && $0.id <= today && $0.metres > 0 }.sorted { $0.id < $1.id }
        dots = self.days.flatMap { day in
            [(day.runMetres, false), (day.walkMetres, true)].compactMap { metres, isWalk in
                guard metres > 0 else { return nil }
                return Dot(
                    id: day.id + (isWalk ? " walk" : " run"), date: Self.noon(day.date, calendar),
                    distance: metres / unit.metres, isWalk: isWalk)
            }
        }
        let end = LocalDate.date(from: today) ?? .now
        let earliest = calendar.date(byAdding: .day, value: 1 - Self.fewestDays, to: end) ?? end
        dates = ChartTicks.wholeDays(min(self.days.first?.date ?? end, earliest)...end, calendar: calendar)
        axis = MilesAxis(longest: dots.map(\.distance).max() ?? 0)
    }

    /// The day out closest to where the chart is touched.
    func nearest(_ date: Date, calendar: Calendar = .current) -> RunDay? {
        days.min {
            abs(Self.noon($0.date, calendar).timeIntervalSince(date))
                < abs(Self.noon($1.date, calendar).timeIntervalSince(date))
        }
    }

    /// Where the dates go: under every day of a week, else at most four of them.
    func ticks(calendar: Calendar = .current) -> [Date] {
        guard dayCount > Self.named else {
            return (0..<dayCount).compactMap {
                calendar.date(byAdding: .day, value: $0, to: dates.lowerBound).map { Self.noon($0, calendar) }
            }
        }
        return ChartTicks.isFewDays(dates)
            ? ChartTicks.days(in: dates, calendar: calendar) : ChartTicks.dates(in: dates, calendar: calendar)
    }

    static func noon(_ day: Date, _ calendar: Calendar) -> Date {
        calendar.date(bySettingHour: 12, minute: 0, second: 0, of: day) ?? day
    }
}

/// The distances beside the miles chart: from zero, at most four round steps.
nonisolated struct MilesAxis: Equatable, Sendable {
    /// Zero first, the top of the chart last.
    let lines: [Double]
    var top: Double { lines.last ?? 1 }

    /// - Parameter longest: the longest dot, in miles or kilometres.
    init(longest: Double) {
        let steps: [Double] = [0.1, 0.2, 0.5, 1, 2, 3, 5, 10, 20, 50]
        let step = steps.first { longest <= $0 * 3 } ?? (longest / 300).rounded(.up) * 100
        let count = max(1, Int((longest / step).rounded(.up)))
        lines = (0...count).map { ((Double($0) * step) * 10).rounded() / 10 }
    }
}
