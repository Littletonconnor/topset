import Foundation
import Store
import Training

/// What a cardio page adds up: how far, or how long for anything that measures no distance.
nonisolated enum CardioMeasure: Hashable, Sendable {
    case distance(DistanceUnit)
    case time

    /// What a page adds up in. Kinds together share only their time, unless
    /// none was logged. One kind counts how far, as long as most of them say
    /// and the latest week isn't only ones that don't: that week would read 0 mi.
    /// - Parameter runs: everything on the page, newest first.
    init(_ runs: [RunSummary], kind: CardioGroup?) {
        let far = runs.count { $0.metres > 0 }
        let week = runs.first.map { LocalDay.weekStart($0.localDate) } ?? ""
        let latest = runs.prefix { $0.localDate >= week }
        let isFar =
            kind == nil
            ? runs.allSatisfy { $0.seconds == nil }
            : far * 2 >= runs.count && latest.contains { $0.metres > 0 }
        guard far > 0, isFar, let scale = runs.first(where: { $0.metres > 0 })?.scale else {
            self = .time
            return
        }
        self = .distance(scale)
    }

    /// Metres or seconds.
    func amount(_ run: RunSummary) -> Double {
        switch self {
        case .distance: run.metres
        case .time: run.seconds ?? 0
        }
    }

    /// "8.7" and "mi", or "141" and "min".
    func figure(_ amount: Double) -> (number: String, unit: String) {
        switch self {
        case .distance(let scale):
            return (scale.value(ofMetres: amount).formatted(), scale.symbol().rawValue)
        case .time:
            return (Int((amount / 60).rounded()).formatted(), String(localized: "min"))
        }
    }

    /// "8.7 mi" or "2 h 21 min".
    func text(_ amount: Double) -> String {
        switch self {
        case .distance(let scale): scale.text(amount)
        case .time: lengthText(amount)
        }
    }

    /// Minutes read well up to here, then hours.
    private static let hoursFrom = 36_000.0

    /// "35" and "mi", "12" and "hours", or how many there were where nothing was measured.
    func total(_ runs: [RunSummary], noun: SessionNoun) -> (number: String, unit: String) {
        let all = runs.map(amount).reduce(0, +)
        guard all > 0 else { return (runs.count.formatted(), runs.count == 1 ? noun.one : noun.many) }
        guard self == .time, all >= Self.hoursFrom else { return figure(all) }
        return ((all / 3600).formatted(.number.precision(.fractionLength(0))), String(localized: "hours"))
    }
}
