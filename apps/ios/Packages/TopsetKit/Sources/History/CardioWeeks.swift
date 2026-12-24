import Foundation
import Store
import Training

/// The time a class or a machine got lately: the last 12 weeks, the total of
/// the last four and how that compares with the four before.
nonisolated struct CardioWeeks: Hashable, Sendable {
    /// Days in the total, today included.
    static let recentDays = 28

    /// Oldest first, empty ones too.
    let chart: [CardioWeek]
    /// Seconds over the last four weeks.
    let recent: Double
    let change: LiftDots.Change
    let frequency: LiftFrequency

    /// - Parameter runs: every one, newest first.
    init(_ runs: [RunSummary], of noun: SessionNoun, now: Date = .now) {
        let today = LocalDate.string(for: now)
        let chart = CardioWeek.last(RunsAndWalksPage.chartWeeks, of: runs.compactMap(\.piece), through: today)
        let start = chart.first.flatMap { LocalDate.date(from: $0.monday) } ?? now
        /// The ones from `days` days, `ago` days back from today.
        func pieces(_ ago: Range<Int>) -> [RunSummary] {
            runs.filter { ago.contains(LocalDay.daysBetween($0.localDate, today)) }
        }
        let latest = pieces(0..<Self.recentDays)
        let recent = latest.compactMap(\.seconds).reduce(0, +)
        let before = pieces(Self.recentDays..<Self.recentDays * 2).compactMap(\.seconds).reduce(0, +)
        let age = runs.last.map { LocalDay.daysBetween($0.localDate, today) } ?? 0
        self.chart = chart
        self.recent = recent
        frequency = LiftFrequency(runs.map(\.startedAt), of: noun, since: start, now: now)
        if latest.isEmpty {
            let day = runs.first?.startedAt.formatted(.dateTime.month(.abbreviated).day()) ?? ""
            change = .note(String(localized: "Last \(noun.one) on \(day)"))
        } else if age < Self.recentDays * 2 - 1 {
            // Too new to compare.
            change = .note(noun.count(latest.count))
        } else {
            change = Self.change(recent, from: before)
        }
    }

    private static func change(_ recent: Double, from before: Double) -> LiftDots.Change {
        let moved = recent - before
        // Under a minute reads as no change, as the total does.
        guard abs(moved) >= 60 else { return .note(String(localized: "Same as the 4 weeks before")) }
        let size = lengthText(abs(moved))
        return moved > 0
            ? .better(size, since: String(localized: "on the 4 weeks before"))
            : .note(String(localized: "\(size) less than the 4 weeks before"))
    }
}
