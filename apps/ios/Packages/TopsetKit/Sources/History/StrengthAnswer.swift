import Foundation
import Store
import Training

/// One answer to "am I getting stronger?": the lifts done lately against
/// where each stood two months ago, or one month for someone newer. Est.
/// maxes, or the heaviest weight or most reps of a lift without one.
struct StrengthAnswer: Equatable {
    enum Verdict: Equatable { case stronger, level, lighter }

    let verdict: Verdict
    /// The first of the month compared with.
    let since: Date
    /// Lifts that moved the way the verdict says; for a level one, those up.
    let count: Int
    /// Lifts compared.
    let of: Int
    /// The lift that moved most that way, and how far: pounds, or reps.
    let exerciseID: String
    let change: Double
    let countsReps: Bool
    /// `change` is an est. max's, not the weight on the bar's.
    let isEstimate: Bool

    /// A lift done within this many days is one the lifter still trains.
    static let recentDays = 28
    /// Fewer lifts than this is one lift's news, which its own page tells.
    static let minimumLifts = 2
    /// Closer than 1% is the same: one set's estimate moves by more.
    static let level = 0.01

    private struct Move {
        let trend: LiftTrend
        let change: Double
        let share: Double
    }

    /// Nil until enough lifts go back to the end of an earlier month.
    init?(_ trends: [LiftTrend], now: Date, calendar: Calendar = .current) {
        guard let recent = calendar.date(byAdding: .day, value: -Self.recentDays, to: now),
            let thisMonth = calendar.dateInterval(of: .month, for: now)?.start
        else { return nil }
        // A hold, a carry or cardio has a number of its own, which isn't strength.
        let current = trends.filter { $0.best == nil && ($0.dates.last ?? .distantPast) >= recent }
        let found = [2, 1].lazy.compactMap { back -> (month: Date, moves: [Move])? in
            guard let month = calendar.date(byAdding: .month, value: -back, to: thisMonth),
                let end = calendar.date(byAdding: .month, value: 1, to: month)
            else { return nil }
            let moves = current.compactMap { Self.move($0, before: end) }
            return moves.count >= Self.minimumLifts ? (month, moves) : nil
        }.first
        guard let (month, moves) = found else { return nil }
        let up = moves.filter { $0.share > Self.level }
        let down = moves.filter { $0.share < -Self.level }
        let half = moves.count / 2
        verdict = up.count > half ? .stronger : down.count > half ? .lighter : .level
        let shown = verdict == .lighter ? down : up
        // By share, so a curl and a squat are judged alike; the id settles a tie.
        let most = (shown.isEmpty ? moves : shown).max {
            (abs($0.share), $1.trend.exerciseID) < (abs($1.share), $0.trend.exerciseID)
        }
        guard let most else { return nil }
        since = month
        count = shown.count
        of = moves.count
        exerciseID = most.trend.exerciseID
        change = most.change
        countsReps = most.trend.climb == .reps
        isEstimate = most.trend.climb == nil
    }

    /// From a lift's last session before a date to its latest one after it.
    private static func move(_ trend: LiftTrend, before end: Date) -> Move? {
        guard let index = trend.dates.lastIndex(where: { $0 < end }), index < trend.values.count - 1,
            let latest = trend.latest, trend.values[index] > 0
        else { return nil }
        let change = latest - trend.values[index]
        return Move(trend: trend, change: change, share: change / trend.values[index])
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

    /// "5 of 6 lifts up, Back Squat most, +13 lb est. max", with what brings a lighter spell back.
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

    /// "+13 lb est. max", "−5 kg", "+2 reps".
    private var amount: String {
        let sign = change < 0 ? "−" : "+"
        guard countsReps else {
            let load = sign + loadLabel(abs(change), whole: true)
            return isEstimate ? String(localized: "\(load) est. max") : load
        }
        let reps = Int(abs(change))
        return sign + (reps == 1 ? String(localized: "1 rep") : String(localized: "\(reps) reps"))
    }
}
