import Contracts
import Foundation
import Training

/// The demo lifter's challenges: one on workouts, one on one lift, one on walks
/// and runs, one on all cardio with two friends, one asked for, one waiting on two of three friends with everyone at the start, two older Weeks together, one of them unanswered, and results from the last weeks.
extension DemoFriends {
    var challenges: ChallengesRecord? {
        read([
            "invites": [
                challenge(
                    "invite", "miles", (0, 6, Self.maya),
                    [
                        member(Self.sam, state: "invited", ["metres": 10_300.0]),
                        member(Self.maya, ["metres": 14_800.0]),
                    ]),
                waiting,
                challenge(
                    "together-asked", "both", (0, 6, Self.sam),
                    [member(Self.sam, ["trained": 2, "planned": 4]), member(Self.theo, state: "invited")]),
            ],
            // With a full bar no walks and runs challenge is on, so Friends shows everyone's trail.
            "running": [workoutsRace, liftRace] + (barIsFull ? [] : [distanceRace]) + [cardioRace, together],
            "past": [lastWeekWon, workoutsLost, duelLost],
            "trophies": trophies,
        ])
    }

    /// Jo is in; it starts once the other two have answered, or in two days.
    private var waiting: JSON {
        challenge(
            "waiting", "miles", (0, 6, Self.sam),
            [
                member(Self.sam), member(Self.jo), member(Self.alexandra, state: "invited"),
                member(Self.theo, state: "invited"),
            ]
        ).merging([
            "several": true, "starts_on": ago(0),
            "ends_on": ago(-6),
            "answer_by": ago(-2),
        ]) { $1 }
    }

    // MARK: Running

    /// Riley has pulled a little further, both with sets left.
    private var workoutsRace: JSON {
        challenge(
            "week", "week", (0, 6, Self.riley),
            [
                member(Self.sam, ["trained": 2, "planned": 4, "sets": 24, "planned_sets": 52]),
                member(Self.riley, ["trained": 3, "planned": 4, "sets": 29, "planned_sets": 45]),
            ])
    }

    /// Bench in its third week of four, with Maya.
    private var liftRace: JSON {
        challenge(
            "lift", "duel", (-14, 13, Self.maya),
            [
                member(Self.sam, ["gain_pct": 3.2, "gain_weeks": [1.1, 1.9, 3.2]]),
                member(Self.maya, ["gain_pct": 1.8, "gain_weeks": [1.4, 1.6, 1.8]]),
            ]
        ).merging(["exercise_id": "barbell-bench-press"]) { $1 }
    }

    private var distanceRace: JSON {
        challenge(
            "miles", "miles", (0, 6, Self.sam),
            [member(Self.sam, ["metres": 10_300.0]), member(Self.jo, ["metres": 8200.0])])
    }

    /// Second of three.
    private var cardioRace: JSON {
        challenge(
            "cardio", "minutes", (0, 6, Self.maya),
            [
                member(Self.sam, ["score": 95]), member(Self.maya, ["score": 140]), member(Self.priya, ["score": 60]),
            ]
        ).merging(["can_pause": false, "several": true]) { $1 }
    }

    private var together: JSON {
        challenge(
            "together", "both", (0, 6, Self.jo),
            [
                member(Self.sam, ["trained": 2, "planned": 4]), member(Self.jo, ["trained": 1, "planned": 2]),
            ])
    }

    // MARK: Finished

    private var lastWeekWon: JSON {
        result(
            "won", "miles", (-7, -1, "won"),
            [
                line(Self.sam, "won", score: miles(12.4), ["metres": miles(12.4)]),
                line(Self.jo, "lost", score: miles(10.1), ["metres": miles(10.1)]),
            ]
        ).merging(["trophies": ["miles_won"]]) { $1 }
    }

    private var workoutsLost: JSON {
        result(
            "week-lost", "week", (-14, -8, "lost"),
            [
                line(Self.sam, "lost", score: 200, ["trained": 2, "planned": 3, "sets": 31, "planned_sets": 45]),
                line(Self.riley, "won", score: 300, ["trained": 4, "planned": 4, "sets": 48, "planned_sets": 48]),
            ])
    }

    private var duelLost: JSON {
        result(
            "lost", "duel", (-49, -22, "lost"),
            [
                line(Self.sam, "lost", score: 0.9, ["gain_pct": 2.6]),
                line(Self.riley, "won", score: 1.4, ["gain_pct": 3.1]),
            ]
        ).merging(["exercise_id": "back-squat"]) { $1 }
    }

    // MARK: Parts

    func miles(_ count: Double) -> Double { count * RunUnit.mi.metres }

    /// - Parameters:
    ///   - run: its first and last days, counted from this Monday, and who started it.
    ///   - members: everyone in it.
    func challenge(
        _ id: String, _ kind: String, _ run: (from: Int, to: Int, by: Person), _ members: [JSON]
    ) -> JSON {
        let waiting = members.contains { $0["state"] as? String == "invited" }
        return [
            "id": "chl_\(id)", "kind": kind, "starts_on": day(run.from), "ends_on": day(run.to),
            "state": waiting ? "invited" : "running", "invited_by": run.by.id, "can_pause": !waiting,
            "members": members,
        ]
    }

    func member(_ person: Person, state: String = "joined", _ more: JSON = [:]) -> JSON {
        Self.named(person).merging(["state": state]) { $1 }.merging(more) { $1 }
    }

    /// - Parameter run: its first and last days, counted from this Monday, and how it went for the reader.
    func result(
        _ id: String, _ kind: String, _ run: (from: Int, to: Int, outcome: String),
        _ members: [JSON]
    ) -> JSON {
        [
            "challenge_id": "chl_\(id)", "kind": kind, "from": day(run.from), "to": day(run.to),
            "outcome": run.outcome, "trophies": [String](), "members": members,
        ]
    }

    func line(_ person: Person, _ outcome: String, score: Double, _ more: JSON) -> JSON {
        Self.named(person).merging(["outcome": outcome, "score": score]) { $1 }.merging(more) { $1 }
    }
}
