import DesignSystem
import Foundation
import Store
import Training

/// The top of History in words and pins: how many lifts are up and since when, and a pin for each lift done lately
/// with a gold plate for what went on it.
struct HistorySky: Equatable {
    /// A lift done lately, as its row has it.
    struct Lift: Equatable {
        let id: String
        let standing: LiftListRow.Standing?
    }

    /// "5 of 6 lifts up", or "History" for someone with cardio alone.
    let title: String
    let detail: String?
    let pins: [PlatePins.Pin]
    /// What a gold plate is; nil when there is no weight to stack.
    let note: String?

    /// Pins that keep room for "Overhead" and "Abduction" at full size.
    static let most = 5
    /// Gold plates a pin holds over its blue one.
    static let plates = 7

    /// - Parameters:
    ///   - lifts: newest first.
    ///   - first: the first workout.
    init(
        _ lifts: [Lift], answer: StrengthAnswer?, first: Date?, now: Date = .now, unit: WeightUnit = .current
    ) {
        // Reps, holds and help have no plates to add: their rows under it say how they went.
        let loaded = lifts.filter { [.weight, .added].contains($0.standing?.number.measure) }.prefix(Self.most)
        let gains = loaded.map { max($0.standing?.gain?.progress ?? 0, 0) }
        let each = Self.each(gains.max() ?? 0, unit: unit)
        pins = zip(loaded, gains).map { lift, gain in
            let gold = gain > 0 ? max(1, Int((gain / each).rounded())) : 0
            let said = lift.standing?.gain.map { gain in
                gain.gained.map { String(localized: "up \($0) \(gain.words)") } ?? gain.words
            }
            return PlatePins.Pin(
                id: lift.id, label: Catalog.shortName(lift.id), done: 1 + gold, best: gold,
                spoken: [Catalog.name(lift.id), said].compactMap(\.self).joined(separator: ", "))
        }
        let size = "\(decimalText(each)) \(unit.symbol)"
        note =
            pins.isEmpty
            ? nil
            : gains.contains { $0 > 0 }
                ? String(localized: "Gold is what you’ve added, a plate for every \(size).")
                : String(localized: "Each \(size) you add is a gold plate.")
        (title, detail) = Self.words(lifts, answer: answer, first: first, now: now)
    }

    /// What one gold plate stands for: the smallest step that fits the biggest gain on a pin.
    static func each(_ most: Double, unit: WeightUnit) -> Double {
        let step = unit == .pounds ? 5.0 : 2.5
        let sizes = [1.0, 2, 4, 5, 10, 20, 40].map { $0 * step }
        return sizes.first { (most / $0).rounded() <= Double(plates) } ?? most / Double(plates)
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
