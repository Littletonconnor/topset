import Contracts
import Foundation

/// Last night's sleep and this morning's HRV from Apple Health, each against
/// the lifter's own usual: plain facts, never a score. Comparisons wait for
/// 14 nights, because a usual needs that many.
nonisolated struct LastNight: Equatable, Sendable {
    struct Fact: Equatable, Sendable {
        let value: Double
        /// "40 min over your usual", "Within your normal", "Learning your usual".
        let note: String
    }

    static let nightsNeeded = 14

    let sleep: Fact?
    let hrv: Fact?
    /// Nights of sleep before today, while fewer than `nightsNeeded`.
    let learningNights: Int?

    /// - Parameter days: (kind, value, "2026-12-11") for the last 30 days or so.
    init?(_ days: [(kind: MetricKind, value: Double, localDate: String)], today: String) {
        let todays = Dictionary(days.filter { $0.localDate == today }.map { ($0.kind, $0.value) }) { _, last in last }
        let before = days.filter { $0.localDate < today }
        let sleeps = before.filter { $0.kind == .sleepMin }.map(\.value)
        let hrvs = before.filter { $0.kind == .hrvMs }.map(\.value)
        guard todays[.sleepMin] != nil || todays[.hrvMs] != nil || !before.isEmpty else { return nil }
        let learning = sleeps.count < Self.nightsNeeded
        learningNights = learning ? sleeps.count : nil
        sleep = todays[.sleepMin].map { value in
            Fact(
                value: value, note: learning ? "Learning your usual" : Self.sleepNote(value, usual: Self.median(sleeps))
            )
        }
        hrv = todays[.hrvMs].map { value in
            let enough = hrvs.count >= Self.nightsNeeded
            return Fact(
                value: value, note: enough ? Self.hrvNote(value, usual: Self.median(hrvs)) : "Learning your normal")
        }
    }

    /// "7 h 40 m".
    static func sleepText(_ minutes: Double) -> String {
        let total = Int(minutes.rounded())
        return "\(total / 60) h \(total % 60) m"
    }

    /// Within 20 minutes counts as usual.
    static func sleepNote(_ minutes: Double, usual: Double) -> String {
        let delta = Int((minutes - usual).rounded())
        guard abs(delta) >= 20 else { return "About your usual" }
        let size = abs(delta) >= 60 ? sleepText(Double(abs(delta))) : "\(abs(delta)) min"
        return "\(size) \(delta > 0 ? "over" : "under") your usual"
    }

    /// Within 10% counts as normal.
    static func hrvNote(_ value: Double, usual: Double) -> String {
        guard usual > 0 else { return "Within your normal" }
        let ratio = value / usual
        if ratio < 0.9 { return "Below your normal" }
        if ratio > 1.1 { return "Above your normal" }
        return "Within your normal"
    }

    static func median(_ values: [Double]) -> Double {
        let sorted = values.sorted()
        guard !sorted.isEmpty else { return 0 }
        let middle = sorted.count / 2
        return sorted.count.isMultiple(of: 2) ? (sorted[middle - 1] + sorted[middle]) / 2 : sorted[middle]
    }
}
