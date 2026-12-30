import Foundation
import Store
import Training

/// Everything a cardio page draws, worked out once per load off the main actor,
/// every span at once, so switching between them is instant.
/// Cardio itself adds up in time and leads to each kind; a kind's own page says how fast, how
/// far and how hard. A lifter who does only one kind has that page from the start.
nonisolated struct CardioPage: Hashable, Sendable {
    /// A kind on the page of all cardio, as a row that opens its page.
    nonisolated struct Kind: Hashable, Sendable, Identifiable {
        let kind: CardioGroup
        /// The last one's exercise, for the picture.
        let exerciseID: String
        /// The day of the last one.
        let detail: String

        var id: CardioGroup { kind }
    }

    /// Days listed before the row that leads to all of them.
    static let latest = 3

    /// Nil for all cardio together.
    let kind: CardioGroup?
    /// Everything on the page, newest first.
    let runs: [RunSummary]
    /// Of all cardio; nil before the first, and on a kind's own page.
    let rack: CardioRack?
    /// Of a kind; nil before the first, and on the page of all cardio.
    let month: CardioMonth?
    let trends: [CardioSpan: CardioTrend]
    /// The kinds with no shelf on the rack, the one done last first; none on a kind's own page.
    let others: [Kind]
    /// Every kind as a row, for text too large for the rack's shelves; none on a kind's own page.
    let kinds: [Kind]
    let figures: [CardioFigure]
    /// Every day with some, newest first.
    let days: [CardioEntry]
    /// "All 14 runs"; nil when the page lists them all.
    let more: String?

    @concurrent
    static func make(
        _ all: [RunSummary], steps: [String: Int], kind: CardioGroup?, unit: RunUnit
    ) async -> CardioPage {
        CardioPage(all, steps: steps, kind: kind, unit: unit, now: .now)
    }

    /// - Parameters:
    ///   - all: every piece of cardio, newest first.
    ///   - steps: by local day, for the page of all of it.
    ///   - asked: the kind asked for; nil for all of it.
    init(_ all: [RunSummary], steps: [String: Int] = [:], kind asked: CardioGroup?, unit: RunUnit, now: Date) {
        let done = Set(all.map { CardioGroup.of($0.exerciseID) })
        let kind = asked ?? (done.count == 1 ? done.first : nil)
        let runs = kind.map { kind in all.filter { CardioGroup.of($0.exerciseID) == kind } } ?? all
        let measure = CardioMeasure(runs, kind: kind)
        let bests = CardioRecord.newBests(runs, unit: unit)
        let rack = kind == nil ? CardioRack(runs, measure: measure, bests: bests, now: now) : nil
        self.kind = kind
        self.runs = runs
        self.rack = rack
        month = kind.flatMap { CardioMonth(runs, kind: $0, measure: measure, now: now) }
        let onRack = Set(rack?.shelves.map(\.kind) ?? [])
        kinds = kind == nil ? Kind.all(runs, now: now) : []
        others = kinds.filter { !onRack.contains($0.kind) }
        let source = CardioTrend.Source(
            runs: runs, kind: kind, steps: asked == nil ? steps : [:], measure: measure, unit: unit, now: now)
        trends = Dictionary(uniqueKeysWithValues: CardioSpan.allCases.map { ($0, CardioTrend(source, span: $0)) })
        figures = kind == nil ? [] : CardioFigure.all(runs, measure: measure, unit: unit, now: now)
        days = RunDay.days(runs).map {
            CardioEntry($0, bests: bests, inTime: measure == .time, unit: unit, now: now)
        }
        more =
            days.count <= Self.latest
            ? nil : kind.map { $0.noun.all(runs.count) } ?? String(localized: "All workouts")
    }
}

nonisolated extension CardioPage.Kind {
    /// The one done last first.
    /// - Parameter runs: every piece of cardio, newest first.
    static func all(_ runs: [RunSummary], now: Date) -> [Self] {
        var seen: Set<CardioGroup> = []
        return runs.compactMap { run in
            let kind = CardioGroup.of(run.exerciseID)
            guard seen.insert(kind).inserted else { return nil }
            return Self(
                kind: kind, exerciseID: run.exerciseID, detail: RunningWords().day(run.localDate, now: now))
        }
    }
}
