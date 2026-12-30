import DesignSystem
import Foundation
import Store
import Training

/// The top of History: how many lifts are up and since when, and a plate for each one, stamped with how far it came.
struct HistorySky: Equatable {
    /// A lift done lately, as its row has it.
    struct Lift: Equatable {
        let id: String
        let standing: LiftListRow.Standing?
    }

    /// "5 of 6 lifts up", or "History" for someone with cardio alone.
    let title: String
    let detail: String?
    /// Nil for someone with cardio alone.
    let rack: GainRack?

    /// - Parameters:
    ///   - lifts: newest first.
    ///   - first: the first workout.
    init(
        _ lifts: [Lift], answer: StrengthAnswer?, first: Date?, now: Date = .now
    ) {
        // Only those the title counts: a lift newer than its month is news on its own row.
        let counted = lifts.filter { answer?.compared.contains($0.id) ?? true }
        let up = counted.compactMap { lift in
            lift.standing?.gain.flatMap { $0.progress > 0 ? Self.gained(lift.id, $0) : nil }
        }
        let plates = up.isEmpty ? lifts.compactMap(Self.standing) : up
        rack = plates.isEmpty ? nil : GainRack(plates, isTall: Self.isTall(lifts.count))
        (title, detail) = Self.words(lifts, answer: answer, first: first, now: now)
    }

    /// Whether there may be two shelves of plates, known before any lift is read.
    static func isTall(_ lifts: Int) -> Bool { lifts > 3 }

    private static func gained(_ id: String, _ gain: LiftGain) -> GainRack.Plate {
        // Help taken off is progress, so it reads as less of it.
        let sign = gain.measure.lessIsBetter ? "\u{2212}" : "+"
        return .init(
            id: id, name: Catalog.name(id), figure: sign + gain.measure.number(gain.progress),
            unit: gain.measure.unit(gain.progress), isGain: true,
            spoken: gain.measure == .help
                ? String(localized: "\(Catalog.name(id)), \(gain.size) less help \(gain.since)")
                : String(localized: "\(Catalog.name(id)), up \(gain.size) \(gain.since)"))
    }

    /// Where a lift is, while none has gone up yet.
    private static func standing(_ lift: Lift) -> GainRack.Plate? {
        guard let number = lift.standing?.number, let now = number.now else { return nil }
        return .init(
            id: lift.id, name: Catalog.name(lift.id), figure: number.measure.number(now),
            unit: number.measure.unit(now), isGain: false,
            spoken: "\(Catalog.name(lift.id)), \(number.measure.text(now))")
    }

    private static func words(
        _ lifts: [Lift], answer: StrengthAnswer?, first: Date?, now: Date
    ) -> (title: String, detail: String?) {
        if let answer { return (answer.title, answer.detail(name: Catalog.name(answer.exerciseID))) }
        // Too new for a month to look back on: each lift against its own first days.
        let since = first.map { String(localized: "Since \(LiftGain.day($0, now: now))") }
        let gains = lifts.compactMap { $0.standing?.gain }
        let up = gains.count { $0.progress > 0 }
        // Cardio alone: its own row says how it goes.
        guard !lifts.isEmpty else { return (String(localized: "History"), since) }
        guard gains.count >= StrengthAnswer.minimumLifts, up > 0 else {
            return (
                lifts.count == 1
                    ? String(localized: "1 lift so far") : String(localized: "\(lifts.count) lifts so far"),
                since
            )
        }
        return (String(localized: "\(up) of \(gains.count) lifts up"), since)
    }
}
