import Contracts
import Foundation

/// What one trophy's sheet says: how many times it was won and when first,
/// then one row per time from the results still on the phone, newest first,
/// each with who it was against and the score.
struct TrophyStoryText: Equatable {
    struct Win: Identifiable, Equatable {
        /// The result's id, to open its page.
        let id: String
        /// "Dec 20", the day it ended.
        let day: String
        /// "Workouts duel with Alex".
        let what: String
        /// "4 of 4 days · 300 points".
        let score: String
    }

    let title: String
    /// "3 times · first on Dec 14", or "Once" when that one is the first.
    let line: String
    let wins: [Win]

    init(kind: TrophyKind, count: Int, past: [ChallengeResultRecord], calendar: Calendar = .current) {
        title = ChallengeText.trophyName(kind)
        let earned = past.filter { $0.trophies.contains(kind) }.sorted { $0.to > $1.to }
        wins = earned.map { result in
            Win(
                id: result.id, day: FriendsText.day(result.to, calendar: calendar),
                what: ChallengeRevealText.what(result, others: result.members.filter { !$0.me }),
                score: result.members.first(where: \.me).map { ChallengeRevealText.score($0, kind: result.kind) } ?? "")
        }
        let times = count == 1 ? "Once" : "\(count) times"
        // Only results from the last year are on the phone; with older wins the first is not among them.
        guard let first = earned.last, earned.count == count else {
            line = times
            return
        }
        line = "\(times) · first on \(FriendsText.day(first.to, calendar: calendar))"
    }
}
