import Foundation
import Store
import Training

/// Everything Cardio draws in time, the one measure a class, a ride and a run
/// share. Worked out once per load off the main actor.
nonisolated struct CardioPage: Sendable {
    /// A week that has some cardio, with its days newest first.
    struct Week: Identifiable, Sendable {
        /// The Monday, "2026-12-21".
        let id: String
        let start: Date
        let seconds: Double
        let days: [RunDay]
    }

    /// The last 12 weeks, oldest first, empty ones too.
    let chart: [CardioWeek]
    /// Every week with something in it, newest first.
    let weeks: [Week]
    /// The longest day in the chart's weeks (or ever, before them): a full bar in the list.
    let longest: Double
    /// The families in the chart, in the order they stack.
    let families: [CardioFamily]

    var thisWeek: CardioWeek? { chart.last }

    /// The order families stack in from the bottom, and read in the legend.
    static let stacking: [CardioFamily] = [.ride, .run, .walk, .other]

    /// Nil for a lifter who only runs and walks: their page adds up in miles.
    @concurrent
    static func page(_ outings: [RunSummary], unit: RunUnit, today: String) async -> CardioPage? {
        CardioPage(outings, unit: unit, today: today)
    }

    init?(_ outings: [RunSummary], unit: RunUnit, today: String) {
        guard !outings.allSatisfy(\.isOnFoot) else { return nil }
        let chart = CardioWeek.last(
            RunsAndWalksPage.chartWeeks, of: outings.compactMap(\.piece), through: today)
        let days = RunDay.days(outings, unit: unit)
        weeks = Dictionary(grouping: days) { LocalDay.weekStart($0.id) }
            .map { monday, days in
                Week(
                    id: monday, start: LocalDate.date(from: monday) ?? .now,
                    seconds: days.map(\.time).reduce(0, +), days: days)
            }
            .sorted { $0.id > $1.id }
        let first = chart.first?.monday ?? today
        let recent = days.filter { $0.id >= first }
        longest = (recent.isEmpty ? days : recent).map(\.time).max() ?? 0
        families = Self.stacking.filter { family in chart.contains { $0.count(family) > 0 } }
        self.chart = chart
    }

    /// The week a tapped bar scrolls to: that one, or the closest before it
    /// with something in it, or the oldest.
    func week(tapped monday: String) -> String? {
        (weeks.first { $0.id <= monday } ?? weeks.last)?.id
    }
}

nonisolated extension RunSummary {
    /// The piece as the week math reads it; nil when no time was logged.
    var piece: CardioWeek.Piece? {
        seconds.map { CardioWeek.Piece(localDate: localDate, seconds: $0, family: family) }
    }
}
