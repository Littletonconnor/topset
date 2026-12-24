import Foundation
import Store
import Training

/// One ride, class or swim as its kind's page lists it: when, what it was,
/// and how fast or how long, worked out once.
nonisolated struct CardioPiece: Hashable, Sendable, Identifiable {
    let run: RunSummary
    /// "Mon, Dec 21", with its year before this one.
    let day: String
    /// "9 mi in 40:15"; without a distance how hard it was, or the app it came from.
    let detail: String?
    /// "13.4", "2:05" or "45 min".
    let value: String?
    /// "mph" or "/500 m".
    let unit: String?

    var id: String { run.id }
    var bpm: Int? { run.avgBpm }

    init(_ run: RunSummary, now: Date = .now) {
        self.run = run
        let thisYear = Calendar.current.isDate(run.startedAt, equalTo: now, toGranularity: .year)
        let style = Date.FormatStyle.dateTime.weekday(.abbreviated).month(.abbreviated).day()
        day = run.startedAt.formatted(thisYear ? style : style.year())
        if let speed = Self.speed(run) {
            let measure = Self.measure(of: run.exerciseID)
            value = measure.number(speed)
            unit = measure == .splitTime ? String(localized: "/500 m") : measure.unit(speed)
        } else {
            value = run.seconds.map(lengthText)
            unit = nil
        }
        detail = Self.detail(run)
    }

    private static func detail(_ run: RunSummary) -> String? {
        guard run.metres > 0 else { return run.effort?.title ?? run.source }
        let distance = run.scale.text(run.metres)
        guard let seconds = run.seconds else { return distance }
        return String(localized: "\(distance) in \(timeText(seconds))")
    }

    /// Speed for a ride, the 500 m time where the distance is in metres.
    static func measure(of exerciseID: String) -> LiftDots.Measure {
        RunFigure.scale(of: exerciseID) == .metres ? .splitTime : .speed
    }

    /// Its speed or 500 m time; nil without both a distance and a time.
    static func speed(_ run: RunSummary) -> Double? {
        measure(of: run.exerciseID) == .splitTime
            ? RunFigure.splitTime(metres: run.metres, seconds: run.seconds)
            : RunFigure.speed(metres: run.metres, seconds: run.seconds, unit: RunUnit(.current))
    }

    /// The fastest of its kind, while `run` is: the only one is no record, and a tie stays with the earlier.
    /// - Parameter kind: every one of the same exercise, newest first.
    static func records(heldBy run: RunSummary, among kind: [RunSummary]) -> [RunsAndWalksPage.Record] {
        let timed = kind.reversed().compactMap { piece in speed(piece).map { (run: piece, speed: $0) } }
        guard timed.count > 1, var best = timed.first else { return [] }
        let less = measure(of: run.exerciseID).lessIsBetter
        for piece in timed.dropFirst() where less ? piece.speed < best.speed : piece.speed > best.speed { best = piece }
        guard best.run.id == run.id else { return [] }
        let piece = CardioPiece(run)
        return [
            RunsAndWalksPage.Record(
                title: SessionNoun.of(run.exerciseID).fastest,
                value: [piece.value, piece.unit].compactMap { $0 }.joined(separator: " "), detail: piece.day,
                isNew: run.id == kind.first?.id, amount: best.speed, localDate: run.localDate)
        ]
    }
}
