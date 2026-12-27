import Foundation
import Store
import Training

/// One answer to "am I getting stronger?": the lifts done lately against
/// where each stood two months ago, or one month for someone newer. It counts the
/// same number and gain as each lift's own row under it, so the two never disagree.
struct StrengthAnswer: Equatable {
    enum Verdict: Equatable { case stronger, level, lighter }

    /// A lift as the list reads it, with the line its est. max draws.
    struct Lift {
        let trend: LiftTrend
        let number: LiftNumber
    }

    let verdict: Verdict
    /// The first of the month compared with.
    let since: Date
    /// Lifts that moved the way the verdict says; for a level one, those up.
    let count: Int
    /// Lifts compared.
    let of: Int
    /// The lift that moved most that way, and how far.
    let exerciseID: String
    let gain: LiftGain

    /// Fewer lifts than this is one lift's news, which its own page tells.
    static let minimumLifts = 2

    private struct Move {
        let exerciseID: String
        let gain: LiftGain
        let share: Double
        /// Lighter and weaker too: fewer pounds for more reps isn't going backwards.
        let isDown: Bool

        var isUp: Bool { gain.progress > 0 }
    }

    /// Nil until enough lifts go back to the end of an earlier month.
    init?(_ lifts: [Lift], now: Date, calendar: Calendar = .current) {
        // A hold, a carry or cardio has a number of its own, which isn't strength.
        let lifts = lifts.filter { $0.trend.best == nil }
        let found = LiftGain.months(before: now, calendar: calendar).lazy.compactMap {
            month -> (month: Date, moves: [Move])? in
            let moves = lifts.compactMap { Self.move($0, since: month, now: now, calendar: calendar) }
            return moves.count >= Self.minimumLifts ? (month, moves) : nil
        }.first
        guard let (month, moves) = found else { return nil }
        let up = moves.filter(\.isUp)
        let down = moves.filter(\.isDown)
        let half = moves.count / 2
        verdict = up.count > half ? .stronger : down.count > half ? .lighter : .level
        let shown = verdict == .lighter ? down : up
        // The id settles a tie.
        let most = (shown.isEmpty ? moves : shown).max {
            (abs($0.share), $1.exerciseID) < (abs($1.share), $0.exerciseID)
        }
        guard let most else { return nil }
        since = month
        count = shown.count
        of = moves.count
        exerciseID = most.exerciseID
        gain = most.gain
    }

    private static func move(_ lift: Lift, since month: Date, now: Date, calendar: Calendar) -> Move? {
        guard let gain = LiftGain(lift.number, sinceMonth: month, now: now, calendar: calendar) else { return nil }
        let strength = calendar.date(byAdding: .month, value: 1, to: month).flatMap { share(lift.trend, before: $0) }
        return Move(
            exerciseID: lift.trend.exerciseID, gain: gain, share: gain.share(strength: strength),
            isDown: gain.progress < 0 && (strength ?? -1) < 0)
    }

    /// How far a lift's est. max moved from its last session before a date to its latest one after it.
    private static func share(_ trend: LiftTrend, before end: Date) -> Double? {
        guard let index = trend.dates.lastIndex(where: { $0 < end }), index < trend.values.count - 1,
            let latest = trend.latest, trend.values[index] > 0
        else { return nil }
        return (latest - trend.values[index]) / trend.values[index]
    }

    /// "Stronger than in October".
    var title: String {
        let month = since.formatted(.dateTime.month(.wide))
        return switch verdict {
        case .stronger: String(localized: "Stronger than in \(month)")
        case .level: String(localized: "Level with \(month)")
        case .lighter: String(localized: "Lighter than in \(month)")
        }
    }

    /// "5 of 6 lifts up, Back Squat most, +20 lb", with what brings a lighter spell back.
    func detail(name: String) -> String {
        let most = String(localized: "\(name) most, \(amount)")
        return switch verdict {
        case .stronger: String(localized: "\(count) of \(of) lifts up, \(most)")
        case .level:
            count < 1
                ? String(localized: "\(of) lifts holding steady")
                : String(localized: "\(count) of \(of) lifts up, \(most)")
        case .lighter: String(localized: "\(count) of \(of) lifts down, \(most). Steady weeks bring it back.")
        }
    }

    /// "+20 lb", "−5 kg", "+2 reps", "10 lb less help".
    private var amount: String {
        guard gain.measure != .help else {
            return gain.progress < 0
                ? String(localized: "\(gain.size) more help") : String(localized: "\(gain.size) less help")
        }
        return (gain.progress < 0 ? "−" : "+") + gain.size
    }
}
