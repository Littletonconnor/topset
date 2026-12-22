import Contracts
import Foundation
import Training

/// The demo lifter's challenges: one of each kind running, an invite to
/// answer, one waiting on a friend, and results from the last weeks.
extension DemoFriends {
    var challenges: ChallengesRecord? {
        read([
            "invites": [
                challenge(
                    "invite", "week", (7, 13, Self.maya),
                    [member(Self.sam, state: "invited"), member(Self.maya)]),
                challenge(
                    "waiting", "duel", (7, 34, Self.sam),
                    [member(Self.sam), member(Self.alexandra, state: "invited")]
                ).merging(["exercise_id": "back-squat"]) { $1 },
            ],
            "running": [workoutsDuel, weekTogether, liftDuel, race, together, milesDuel, milesRace],
            "past": [lastWeekWon, duelLost, goalReached],
            "trophies": trophies,
        ])
    }

    // MARK: Running

    private var workoutsDuel: JSON {
        challenge(
            "week", "week", (0, 6, Self.riley),
            [member(Self.sam, week([0], of: 4)), member(Self.riley, week([0, 1], of: 4))])
    }

    private var weekTogether: JSON {
        challenge(
            "both", "both", (0, 6, Self.jo),
            [member(Self.sam, week([0], of: 4)), member(Self.jo, week([0, 1], of: 2))])
    }

    private var liftDuel: JSON {
        challenge(
            "duel", "duel", (-14, 13, Self.sam),
            [
                member(Self.sam, climb(1.3, level: "intermediate", [0.8, 1.7, 2.1], usual: 3.2)),
                member(Self.riley, climb(1.1, level: "advanced", [0.4, 0.9, 1.2], usual: 2.2)),
            ]
        ).merging(["exercise_id": "barbell-bench-press"]) { $1 }
    }

    /// Nine people, Sam sixth, so the board shows the top three, a gap, then Sam's neighbours.
    private var race: JSON {
        let others = ["Ana Ruiz", "Ben Cole", "Chidi Eze", "Dana Fox"].enumerated().map { index, name in
            Person(id: "ath_race\(index)", name: name)
        }
        let people =
            [Self.maya, Self.riley] + others.prefix(3) + [Self.sam, Self.jo, Self.alexandra] + others.suffix(1)
        let members = people.enumerated().map { place, person in
            member(
                person,
                week(place < 3 ? [0, 1] : place < 7 ? [0] : [], of: 4)
                    .merging([
                        "score": max(0, 150 - Double(place) * 14), "weeks_won": max(0, 3 - place),
                        "season_points": 940 - Double(place) * 65,
                    ]) { $1 })
        }
        return challenge(
            "league", "league", (-28, 55, Self.maya), members
        ).merging(["last_week": lastWeek([(Self.maya, 300), (Self.sam, 275), (Self.riley, 225)])]) { $1 }
    }

    private var together: JSON {
        let days = [(Self.sam, 9), (Self.riley, 11), (Self.maya, 8), (Self.jo, 6), (Self.alexandra, 4)]
        let members = days.map { person, trained in
            member(person, ["trained": trained, "planned": 16, "days": person.id == Self.riley.id ? [ago(0)] : []])
        }
        return challenge("goal", "goal", (0, 6, Self.riley), members)
            .merging(["starts_on": monthEnds.first, "ends_on": monthEnds.last]) { $1 }
    }

    private var milesDuel: JSON {
        challenge(
            "miles", "miles", (0, 6, Self.sam),
            [member(Self.sam, ["metres": miles(6.2)]), member(Self.riley, ["metres": miles(4.8)])])
    }

    private var milesRace: JSON {
        let totals = [(Self.maya, 41.3, 5.1), (Self.sam, 36.9, 6.2), (Self.theo, 22.4, 3.0)]
        let members = totals.map { person, all, week in
            member(person, ["total_m": miles(all), "metres": miles(week), "score": miles(week)])
        }
        return challenge(
            "miles-race", "miles_race", (-14, 13, Self.maya), members
        ).merging(["last_week": lastWeek([(Self.sam, miles(12.4)), (Self.maya, miles(11.8)), (Self.theo, miles(7.7))])])
        { $1 }
    }

    // MARK: Finished

    private var lastWeekWon: JSON {
        result(
            "won", "week", (-7, -1, "won"),
            [
                line(Self.sam, "won", score: 300, ["trained": 4, "planned": 4, "days": [-7, -6, -4, -3].map(day)]),
                line(Self.riley, "lost", score: 225, ["trained": 3, "planned": 4, "days": [-7, -5, -3].map(day)]),
            ]
        ).merging(["trophies": ["week_won", "plan_kept"]]) { $1 }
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

    private var goalReached: JSON {
        result(
            "reached", "goal", (-77, -50, "won"),
            [
                line(Self.sam, "won", score: 15, ["trained": 15, "planned": 16]),
                line(Self.maya, "won", score: 13, ["trained": 13, "planned": 12]),
                line(Self.jo, "won", score: 9, ["trained": 9, "planned": 8]),
            ]
        ).merging(["trophies": ["goal_reached"]]) { $1 }
    }

    // MARK: Parts

    func miles(_ count: Double) -> Double { count * RunUnit.mi.metres }

    /// - Parameters:
    ///   - run: its first and last days, counted from this Monday, and who started it.
    ///   - members: everyone in it; a duel's lift or a race's last week is merged in after.
    private func challenge(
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

    /// Days of a plan done this week, and the points they make.
    private func week(_ days: [Int], of planned: Int) -> JSON {
        let done = trained(days)
        return [
            "trained": done.count, "planned": planned, "days": done,
            "score": (Double(done.count) / Double(planned) * 300).rounded(),
        ]
    }

    private func climb(_ pace: Double, level: String, _ gains: [Double], usual: Double) -> JSON {
        ["score": pace, "level": level, "gain_weeks": gains, "gain_pct": gains.last ?? 0, "usual_pct": usual]
    }

    private func lastWeek(_ places: [(Person, Double)]) -> JSON {
        [
            "from": day(-7), "to": day(-1),
            "places": places.enumerated().map { index, entry in
                Self.named(entry.0).merging(["score": entry.1, "place": index + 1]) { $1 }
            },
        ]
    }

    /// - Parameter run: its first and last days, counted from this Monday, and how it went for the reader.
    private func result(
        _ id: String, _ kind: String, _ run: (from: Int, to: Int, outcome: String),
        _ members: [JSON]
    ) -> JSON {
        [
            "challenge_id": "chl_\(id)", "kind": kind, "from": day(run.from), "to": day(run.to),
            "outcome": run.outcome, "trophies": [String](), "members": members,
        ]
    }

    private func line(_ person: Person, _ outcome: String, score: Double, _ more: JSON) -> JSON {
        Self.named(person).merging(["outcome": outcome, "score": score]) { $1 }.merging(more) { $1 }
    }
}
