import Contracts
import Foundation

/// The demo lifter's challenges that start themselves: three on, second on miles, and Maya asking about a fourth.
extension DemoFriends {
    var automatic: AutomaticChallengesRecord? { automatic(wins: []) }

    /// The same, with last month's miles won.
    var automaticWon: AutomaticChallengesRecord? {
        automatic(wins: [["kind": "miles", "month": "\(month(-1))-01", "weeks_won": 3, "weeks": 4]])
    }

    private func automatic(wins: [JSON]) -> AutomaticChallengesRecord? {
        read([
            "challenges": [
                running(
                    "plan", [Self.maya, Self.jo],
                    now: [
                        stood(Self.maya, 1, 38, planned: 45), stood(Self.sam, 2, 31, planned: 48),
                        stood(Self.jo, 3, 12, planned: 30),
                    ],
                    last: [stood(Self.sam, 1, 48, planned: 48), stood(Self.maya, 2, 41, planned: 45)]),
                running(
                    "miles", [Self.maya, Self.riley],
                    now: [
                        won(2, stood(Self.maya, 1, 14_810)), won(1, stood(Self.sam, 2, 10_950)),
                        stood(Self.riley, 3, 6_920),
                    ],
                    last: [stood(Self.maya, 1, 21_250), stood(Self.sam, 2, 19_320), stood(Self.riley, 3, 9_010)]),
                ["kind": "minutes", "every": "week", "on": false, "answered": true, "friends": [Self.jo.id]],
                [
                    "kind": "fastest_mile", "every": "month", "on": false, "answered": false, "friends": [Self.maya.id],
                ],
                running(
                    "new_bests", [Self.riley, Self.jo],
                    now: [stood(Self.riley, 1, 9), stood(Self.sam, 2, 4), stood(Self.jo, 3, 3)], last: nil),
            ],
            "wins": wins,
        ])
    }

    private func running(_ kind: String, _ friends: [Person], now: [JSON], last: [JSON]?) -> JSON {
        let weekly = kind != "new_bests"
        let month = Calendar.iso.dateInterval(of: .month, for: today)
        let (from, to) =
            weekly
            ? (day(0), day(6))
            : (
                LocalDate.string(for: month?.start ?? today),
                LocalDate.string(for: month?.end.addingTimeInterval(-3600) ?? today)
            )
        var challenge: JSON = [
            "kind": kind, "every": weekly ? "week" : "month", "on": true, "answered": true, "starts_on": from,
            "friends": friends.map(\.id), "now": ["from": from, "to": to, "standings": now] as JSON,
        ]
        if let last { challenge["last"] = ["from": day(-7), "to": day(-1), "standings": last] as JSON }
        return challenge
    }

    private func stood(_ person: Person, _ place: Int, _ score: Double, planned: Int? = nil) -> JSON {
        var standing: JSON = [
            "athlete_id": person.id, "display_name": person.name, "me": person.isMe, "place": place, "score": score,
            "weeks_won": 0,
        ]
        standing["planned"] = planned
        return standing
    }

    /// Someone's standing, with the weeks they have won this month.
    private func won(_ weeks: Int, _ standing: JSON) -> JSON { standing.merging(["weeks_won": weeks]) { $1 } }
}
