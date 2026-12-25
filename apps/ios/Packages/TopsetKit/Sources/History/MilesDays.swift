import Foundation
import Store
import Training

/// The days out on the miles chart: a bar for each, its walks stacked on its
/// runs. The dates start at the first one, so a lifter who has just started
/// never sees weeks of nothing, and go back four weeks at most, so a day's bar
/// stays wide enough to see and touch. Worked out once per load off the main actor.
nonisolated struct MilesDays: Sendable {
    struct Bar: Identifiable, Hashable, Sendable {
        let id: String
        /// Noon of its day, over the day's label.
        let date: Date
        /// In miles or kilometres.
        let distance: Double
        let isWalk: Bool
        /// The day's whole distance, on the bar at the top of its stack.
        let total: Double?
    }

    /// The fewest days across, so a first week's bars don't crowd one edge.
    static let fewestDays = 5
    /// The most days across.
    static let mostDays = 28
    /// Up to this many days across, each one is named and has its distance over it.
    static let named = 7

    /// Each day out, oldest first.
    let days: [RunDay]
    let bars: [Bar]
    /// Whole days: the start of the first to the end of today.
    let dates: ClosedRange<Date>
    let axis: MilesAxis

    var isNamed: Bool { dayCount <= Self.named }
    var hasBoth: Bool { bars.contains(where: \.isWalk) && bars.contains { !$0.isWalk } }
    var dayCount: Int { Int((dates.upperBound.timeIntervalSince(dates.lowerBound) / 86_400).rounded()) }

    /// - Parameters:
    ///   - days: every day out, in any order.
    ///   - today: "2026-12-24", the last day across.
    init(_ days: [RunDay], unit: RunUnit, today: String, calendar: Calendar = .current) {
        let end = LocalDate.date(from: today) ?? .now
        let first = LocalDate.string(for: calendar.date(byAdding: .day, value: 1 - Self.mostDays, to: end) ?? end)
        self.days = days.filter { $0.id >= first && $0.id <= today && $0.metres > 0 }.sorted { $0.id < $1.id }
        bars = self.days.flatMap { day in
            let total = (day.runMetres + day.walkMetres) / unit.metres
            return [(day.runMetres, false), (day.walkMetres, true)].compactMap { metres, isWalk -> Bar? in
                guard metres > 0 else { return nil }
                return Bar(
                    id: day.id + (isWalk ? " walk" : " run"), date: Self.noon(day.date, calendar),
                    distance: metres / unit.metres, isWalk: isWalk,
                    total: isWalk || day.walkMetres <= 0 ? total : nil)
            }
        }
        let earliest = calendar.date(byAdding: .day, value: 1 - Self.fewestDays, to: end) ?? end
        dates = ChartTicks.wholeDays(min(self.days.first?.date ?? end, earliest)...end, calendar: calendar)
        axis = MilesAxis(longest: bars.compactMap(\.total).max() ?? 0)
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
        guard !isNamed else {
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

    /// - Parameter longest: the longest day, in miles or kilometres.
    init(longest: Double) {
        let steps: [Double] = [0.1, 0.2, 0.5, 1, 2, 3, 5, 10, 20, 50]
        let step = steps.first { longest <= $0 * 3 } ?? (longest / 300).rounded(.up) * 100
        let count = max(1, Int((longest / step).rounded(.up)))
        lines = (0...count).map { ((Double($0) * step) * 10).rounded() / 10 }
    }
}
