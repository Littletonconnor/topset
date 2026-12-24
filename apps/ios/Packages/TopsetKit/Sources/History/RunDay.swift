import Foundation
import Store
import Training

/// One day's cardio added up: a single row in the list, however many
/// times the lifter did some.
nonisolated struct RunDay: Identifiable, Hashable, Sendable {
    /// The day, "2026-12-21".
    let id: String
    let date: Date
    /// Newest first, never empty.
    let outings: [RunSummary]
    let runMetres: Double
    let walkMetres: Double
    /// Nil when any of them has only its distance, so a total never reads short.
    let seconds: Double?
    /// Seconds per mile or km over the whole day. Nil for a day with both: a
    /// walk and a run don't share a mile time.
    let pace: Double?

    var metres: Double { runMetres + walkMetres }
    var walks: Int { outings.count(where: \.isWalk) }
    var runs: Int { outings.count { $0.isOnFoot && !$0.isWalk } }

    /// Only runs and walks, which add up in miles. A day with anything else adds up in time.
    var isOnFoot: Bool { outings.allSatisfy(\.isOnFoot) }
    /// The time that was logged, for a day that adds up in time.
    var time: Double { outings.compactMap(\.seconds).reduce(0, +) }

    /// The only one of the day; nil when there were more.
    var only: RunSummary? { outings.count == 1 ? outings.first : nil }

    init(id: String, outings: [RunSummary], unit: RunUnit) {
        self.id = id
        self.outings = outings.sorted { $0.startedAt > $1.startedAt }
        date = LocalDate.date(from: id) ?? outings.first?.startedAt ?? .now
        runMetres = outings.filter { $0.isOnFoot && !$0.isWalk }.map(\.metres).reduce(0, +)
        walkMetres = outings.filter(\.isWalk).map(\.metres).reduce(0, +)
        let times = outings.compactMap(\.seconds)
        seconds = times.count == outings.count ? times.reduce(0, +) : nil
        let isMixed = runMetres > 0 && walkMetres > 0
        pace = isMixed ? nil : RunRecords.pace(metres: runMetres + walkMetres, seconds: seconds, unit: unit)
    }

    /// Every day with some, newest first.
    static func days(_ outings: [RunSummary], unit: RunUnit) -> [RunDay] {
        Dictionary(grouping: outings, by: \.localDate)
            .map { RunDay(id: $0, outings: $1, unit: unit) }
            .sorted { $0.id > $1.id }
    }
}
