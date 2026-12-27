import Contracts
import Foundation

/// The demo lifter's challenges on one thing, each part way: behind on the hang
/// and the mile, ahead on the bench, and a deck nobody but a friend has been through.
extension DemoFriends {
    var feats: [JSON] { [pushUps, mostReps, deck, hang, mile, firstMiles] }

    /// The lifter and Maya with their scores.
    private func feat(_ id: String, _ mine: JSON, _ hers: JSON, _ more: JSON) -> JSON {
        challenge(id, id, (0, 6, Self.maya), [member(Self.sam, mine), member(Self.maya, hers)])
            .merging(more) { $1 }
    }

    private var pushUps: JSON { feat("push_ups", ["score": 64], ["score": 51], ["target": 100]) }

    private var mostReps: JSON {
        feat("most_reps", ["score": 12], ["score": 9], ["exercise_id": "barbell-bench-press", "load_lb": 135])
    }

    private var hang: JSON { feat("hang", ["score": 44], ["score": 58], [:]) }

    private var mile: JSON { feat("fastest_mile", ["score": 478], ["score": 462], [:]) }

    private var firstMiles: JSON {
        feat(
            "first_miles", ["score": miles(16.8), "metres": miles(16.8)],
            ["score": miles(13.1), "metres": miles(13.1)], ["goal_m": 42_195, "ends_on": day(27)])
    }

    private var deck: JSON {
        feat("deck", [:], ["score": 860], ["target": 26, "deck": (0..<26).map(card)])
    }

    /// The same shuffle every time: 7 steps through the 52 reach each card once.
    private func card(_ place: Int) -> JSON {
        let suits = ["spades", "hearts", "clubs", "diamonds"]
        let card = (place * 7 + 7) % 52
        let rank = card % 13 + 1
        return ["suit": suits[card / 13], "rank": rank, "reps": rank == 1 ? 11 : min(rank, 10)]
    }
}
