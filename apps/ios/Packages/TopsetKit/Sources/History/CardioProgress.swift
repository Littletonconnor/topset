import Foundation
import Store
import Training

/// Whether one kind of cardio is getting better, worked out once for a range:
/// a dot for every ride at its speed (a rower's 500 m time), or for a class
/// that has only its time, the time each week. Then every one as a row.
nonisolated struct CardioProgress: Hashable, Sendable {
    nonisolated enum Chart: Hashable, Sendable {
        case dots(LiftDots)
        case weeks(CardioWeeks)
    }

    let chart: Chart
    /// Newest first.
    let pieces: [CardioPiece]

    /// - Parameters:
    ///   - runs: every one of the kind, newest first, never empty.
    ///   - start: the first day the dots show. The weeks are always the last 12.
    init(_ runs: [RunSummary], exerciseID: String, since start: Date, now: Date = .now) {
        pieces = runs.map { CardioPiece($0, now: now) }
        let noun = SessionNoun.of(exerciseID)
        let measure = CardioPiece.measure(of: exerciseID)
        let dots = runs.reversed().compactMap { run in
            CardioPiece.speed(run).map { speed in
                LiftDots.Dot(
                    id: run.id, date: run.startedAt, value: speed, sets: CardioPiece(run, now: now).detail ?? "",
                    isLight: false)
            }
        }
        // A distance typed once in a while would leave most of them off a chart of speed.
        guard !dots.isEmpty, dots.count * 2 >= runs.count else {
            chart = .weeks(CardioWeeks(runs, of: noun, now: now))
            return
        }
        chart = .dots(
            LiftDots(
                measure, dots, since: start,
                frequency: LiftFrequency(runs.map(\.startedAt), of: noun, since: start, now: now)))
    }

    @concurrent
    static func make(_ runs: [RunSummary], exerciseID: String, since start: Date) async -> CardioProgress {
        CardioProgress(runs, exerciseID: exerciseID, since: start)
    }
}
