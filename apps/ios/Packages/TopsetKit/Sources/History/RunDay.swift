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
    /// Nil when any of them has only its distance, so a total never reads short.
    let seconds: Double?

    /// The time that was logged, for a day that adds up in time.
    var time: Double { outings.compactMap(\.seconds).reduce(0, +) }

    /// The only one of the day; nil when there were more.
    var only: RunSummary? { outings.count == 1 ? outings.first : nil }

    init(id: String, outings: [RunSummary]) {
        self.id = id
        self.outings = outings.sorted { $0.startedAt > $1.startedAt }
        date = LocalDate.date(from: id) ?? outings.first?.startedAt ?? .now
        let times = outings.compactMap(\.seconds)
        seconds = times.count == outings.count ? times.reduce(0, +) : nil
    }

    /// Every day with some, newest first.
    static func days(_ outings: [RunSummary]) -> [RunDay] {
        Dictionary(grouping: outings, by: \.localDate)
            .map { RunDay(id: $0, outings: $1) }
            .sorted { $0.id > $1.id }
    }
}
