import Contracts
import Foundation

/// The demo lifter's games: the ball in their hands and ready to throw, a
/// bingo card one square from a row, a low sun, a relay on their leg, a set to match, one of their own to call, and `feats`.
extension DemoFriends {
    var games: ChallengesRecord? {
        read([
            "invites": [
                challenge(
                    "bingo-asked", "bingo", (0, 6, Self.riley),
                    [member(Self.sam, state: "invited"), member(Self.riley)])
            ],
            "running": [ball, bingo, sun, relay, matchToAnswer, matchToCall] + feats,
            "past": [ballLost, sunKept],
            "trophies": [["kind": "sun_kept", "count": 1]],
        ])
    }

    /// Now, less some hours, as the server writes it.
    private func hours(_ count: Double) -> String { Date.now.addingTimeInterval(count * 3600).ISO8601Format() }

    private var ball: JSON {
        challenge(
            "ball", "ball", (0, 6, Self.jo), [member(Self.sam), member(Self.jo), member(Self.maya), member(Self.riley)]
        ).merging([
            "several": true, "playing_for": "Coffee",
            "ball": [
                "holder_id": Self.sam.id, "from_id": Self.jo.id, "since": hours(-20), "can_throw": true,
                "to_ids": [Self.maya.id, Self.riley.id],
            ],
        ]) { $1 }
    }

    private var bingo: JSON {
        challenge(
            "bingo", "bingo", (0, 6, Self.maya),
            [
                member(Self.sam, ["score": 3, "squares": [0, 4, 7]]),
                member(Self.maya, ["score": 3, "squares": [0, 1, 3]]), member(Self.jo, ["score": 1, "squares": [4]]),
            ]
        ).merging([
            "several": true,
            "card": [
                "sets_15", "cardio_30", "new_best", "two_miles", "workout", "before_9", "new_exercise", "two_in_three",
                "weekend",
            ],
        ]) { $1 }
    }

    private var sun: JSON {
        challenge(
            "sun", "sun", (0, 6, Self.maya),
            [
                member(Self.sam, ["trained": 2, "planned": 4]), member(Self.maya, ["trained": 1, "planned": 3]),
                member(Self.jo, ["trained": 1, "planned": 3]),
            ]
        ).merging(["several": true, "sun": ["height": 0.13, "by_morning": -0.04, "lift": 0.18]]) { $1 }
    }

    private var relay: JSON {
        challenge(
            "relay", "relay", (0, 6, Self.maya),
            [
                member(Self.maya, ["metres": miles(4), "leg_m": miles(4)]),
                member(Self.sam, ["metres": miles(1.6), "leg_m": miles(5), "baton": true]),
                member(Self.jo, ["metres": 0, "leg_m": miles(3)]),
            ]
        ).merging(["several": true]) { $1 }
    }

    private var matchToAnswer: JSON {
        challenge(
            "match", "match", (-7, 20, Self.maya),
            [
                member(Self.sam, ["letters": 2, "target": 20, "bests": bests(25, 48)]),
                member(Self.maya, ["letters": 1, "bests": bests(15, 30)]),
            ]
        ).merging(["match": call(by: Self.maya, ["move": "push-up", "amount": 12])]) { $1 }
    }

    private var matchToCall: JSON {
        challenge(
            "match-call", "match", (0, 27, Self.sam),
            [member(Self.sam, ["letters": 0, "bests": bests(25, 48)]), member(Self.jo, ["bests": bests(18, 40)])]
        ).merging(["match": call(by: Self.sam)]) { $1 }
    }

    private func call(by person: Person, _ set: JSON = [:]) -> JSON {
        ["round": 3, "caller_id": person.id, "due_at": hours(26)].merging(set) { $1 }
    }

    private func bests(_ pushUps: Int, _ squats: Int) -> [JSON] {
        [
            ["move": "push-up", "best": pushUps], ["move": "bodyweight-squat", "best": squats],
            ["move": "plank", "best": 110], ["move": "wall-sit", "best": 90],
        ]
    }

    private var ballLost: JSON {
        result(
            "ball-lost", "ball", (-7, -1, "lost"),
            [line(Self.sam, "lost", score: 0, [:]), line(Self.riley, "won", score: 1, [:])])
    }

    private var sunKept: JSON {
        result(
            "sun-kept", "sun", (-14, -8, "won"),
            [
                line(Self.sam, "won", score: 4, ["trained": 4, "planned": 4]),
                line(Self.maya, "won", score: 3, ["trained": 3, "planned": 3]),
            ]
        ).merging(["trophies": ["sun_kept"]]) { $1 }
    }
}
