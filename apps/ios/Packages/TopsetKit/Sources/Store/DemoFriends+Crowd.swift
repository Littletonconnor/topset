import Contracts
import Foundation

/// Fifty friends, half with a name as long as Topset takes, for the lifter at the limits: everyone on
/// every ranking, a full list of latest workouts, ten asking and a challenge as big as they come.
extension DemoFriends {
    static let crowd: [Person] = {
        let first = [
            "Riley", "Maya", "Jo", "Alexandra", "Theo", "Priya", "Ben", "Maximiliano", "Saoirse", "Wolfeschlegel",
        ]
        let last = ["Chen", "Okafor", "Park", "Fitzgerald-Montgomery-Okonkwo-Lindqvist", "Hubert Blaine"]
        return (0..<50).map { place in
            let name = "\(first[place % first.count]) \(last[place / first.count])"
            return Person(id: "ath_crowd\(place)", name: String(name.prefix(40)))
        }
    }()

    private static let crowdLifts = [bench, "back-squat", "deadlift", "overhead-press", "romanian-deadlift"]

    var crowdTab: FriendsTabRecord? {
        read([
            "people": [crowdPerson(Self.sam, 0)] + Self.crowd.enumerated().map { crowdPerson($1, $0 + 1) },
            "latest": (0..<30).map { crowdWorkout(Self.crowd[$0], daysAgo: $0 / 5, lifts: 12) },
            "mine": [crowdWorkout(Self.sam, daysAgo: 0, lifts: 12)],
            "week": [
                "from": day(0), "planned": 7 * 51,
                "plates": Self.crowd.flatMap { person in
                    (0..<5).map { ["athlete_id": person.id, "local_date": ago($0), "new_best": $0 == 0] as JSON }
                },
                "distances": Self.crowd.enumerated().map { place, person -> JSON in
                    ["athlete_id": person.id, "metres": 160_000 - Double(place) * 3100]
                },
            ] as JSON,
            "strength": Self.crowdLifts.map(crowdBoard), "gains": [crowdBoard("leg-press")],
            "asks": (0..<10).map { place -> JSON in
                [
                    "athlete_id": "ath_asks\(place)", "display_name": Self.crowd[30 + place].name,
                    "asked_at": today.ISO8601Format(), "mutual": Self.crowd.map(\.name).sorted(),
                ]
            },
        ])
    }

    var crowdLeaderboard: FriendLeaderboardRecord? {
        let everyone = [Self.sam] + Self.crowd
        let ranked = { (kind: String, top: Double, more: JSON) -> JSON in
            [
                "kind": kind,
                "entries": everyone.enumerated().map { place, person -> JSON in
                    ["athlete_id": person.id, "value": top - Double(place) * top / 100].merging(more) { $1 }
                }, "private": [String](),
            ]
        }
        let set: JSON = ["load_lb": 1003.1, "reps": 1, "rpe": 10]
        return read([
            "from": day(-84),
            "people": everyone.enumerated().map { place, person -> JSON in
                Self.named(person).merging([
                    "trophies": [["kind": "miles_won", "count": 120 - place], ["kind": "week_won", "count": 51]],
                    "weeks": (0..<13).map { ($0 + place) % 7 != 0 }, "new_bests": 312 - place,
                ]) { $1 }
            },
            "records": Self.crowdLifts.map {
                ranked("lift", 1003.1, ["set": set]).merging(["exercise_id": $0]) { $1 }
            } + [
                ranked("pull_ups", 100, [:]),
                ranked("most_added", 220, ["exercise_id": "single-arm-cable-rear-delt-fly"]),
                ranked("longest_outing", 160_934, ["local_date": ago(3)]),
            ],
            "bests": (0..<40).map { place -> JSON in
                [
                    "athlete_id": Self.crowd[place].id, "exercise_id": "single-arm-cable-rear-delt-fly",
                    "local_date": ago(place / 4), "e1rm_lb": 1003.1, "was_lb": 992.1,
                ]
            },
        ])
    }

    /// Ten people in one, twelve more running, five asked for and a year of results.
    var crowdChallenges: ChallengesRecord? {
        let ten = [Self.sam] + Self.crowd.prefix(9)
        let miles = { (id: String) -> JSON in
            self.challenge(
                id, "miles", (0, 6, Self.crowd[3]),
                ten.enumerated().map { self.member($1, ["metres": 160_934 - Double($0) * 9000]) }
            ).merging(["several": true, "playing_for": "Dinner at the place by the g"]) { $1 }
        }
        return read([
            "invites": (0..<5).map { place in
                challenge(
                    "asked\(place)", "week", (0, 6, Self.crowd[30 + place]),
                    [member(Self.sam, state: "invited"), member(Self.crowd[30 + place])])
            },
            "running": (0..<6).map { miles("crowd\($0)") }
                + (0..<6).map { place in
                    challenge(
                        "sets\(place)", "week", (0, 6, Self.sam),
                        [
                            member(Self.sam, ["trained": 7, "planned": 7, "sets": 210, "planned_sets": 210]),
                            member(
                                Self.crowd[30 + place],
                                ["trained": 6, "planned": 7, "sets": 199, "planned_sets": 210]),
                        ])
                },
            "past": (1...40).map { week in
                result(
                    "past\(week)", "miles", (-7 * week, -7 * week + 6, week % 2 == 0 ? "won" : "lost"),
                    ten.enumerated().map { place, person in
                        line(
                            person, (place == 0) == (week % 2 == 0) ? "won" : "lost",
                            score: 160_934 - Double(place) * 9000, ["metres": 160_934 - Double(place) * 9000])
                    })
            },
            "trophies": [["kind": "miles_won", "count": 120], ["kind": "week_won", "count": 51]],
        ])
    }

    var crowdMonth: FriendsMonthRecord? {
        read([
            "month": month(-1),
            "people": ([Self.sam] + Self.crowd).map { person -> JSON in
                Self.named(person).merging([
                    "days": 31, "planned": 31, "strength_pct": 12.4, "new_bests": 48,
                    "top_lift": ["exercise_id": "single-arm-cable-rear-delt-fly", "gain_lb": 110.2] as JSON,
                ]) { $1 }
            },
            // Everyone tied on the plan.
            "awards": Self.crowd.map { ["kind": "consistent", "athlete_id": $0.id] },
        ])
    }

    /// The page of the friend with the longest name.
    var crowdPage: FriendPageRecord? {
        let friend = Self.crowd[30]
        return read([
            "friend": crowdPerson(friend, 1), "last_month_days": 31,
            "lifts": Self.crowdLifts.map {
                ["exercise_id": $0, "mine": "elite", "theirs": "elite", "my_gain_pct": 112.4, "their_gain_pct": 98.6]
                    as JSON
            },
            "trained": Self.crowdLifts.map {
                ["exercise_id": $0, "last_date": ago(0), "gain_pct": 112.4, "weight": ["load_lb": 1003.1]] as JSON
            },
            "workouts": (0..<60).map { crowdWorkout(friend, daysAgo: $0, lifts: 12) },
            "record": ["won": 120, "lost": 98, "tied": 11],
            "trophies": [["kind": "miles_won", "count": 120], ["kind": "week_won", "count": 51]],
            "runs_together": ["runs": 31, "metres": 412_000],
            "friends": Self.crowd.map { person -> JSON in
                [
                    "athlete_id": person.id, "display_name": person.name, "standing": "stranger",
                    "mutual": Self.crowd.map(\.name).sorted(),
                ]
            }, "friends_count": 100,
        ])
    }

    /// Trained every day of the 13 weeks, a new best every other day.
    private func crowdPerson(_ person: Person, _ place: Int) -> JSON {
        let days = (0..<84).filter { ($0 + place) % 7 != 6 }.map(ago).sorted()
        var json = Self.named(person)
        if !person.isMe { json["friends_since"] = "2021-03-02T09:00:00Z" }
        json["week"] = ["trained": 7 - place % 8, "planned": 7]
        json["days"] = days
        json["best_days"] = days.enumerated().filter { $0.offset.isMultiple(of: 2) }.map(\.element)
        json["lifts"] = Self.crowdLifts
        return json
    }

    private func crowdWorkout(_ person: Person, daysAgo: Int, lifts: Int) -> JSON {
        let ids = [
            "single-arm-cable-rear-delt-fly", Self.bench, "back-squat", "deadlift", "overhead-press", "leg-press",
            "romanian-deadlift", "barbell-row", "lat-pulldown", "dumbbell-curl", "close-grip-bench-press", "pull-up",
        ]
        return [
            "session_id": person.isMe ? lastWorkout : "ses_\(person.id)_\(daysAgo)", "athlete_id": person.id,
            "display_name": person.name, "name": "Lower body strength and posterior chain", "local_date": ago(daysAgo),
            "minutes": 184,
            "lifts": ids.prefix(lifts).map {
                ["exercise_id": $0, "new_best": true, "top_set": ["load_lb": 1003.1, "reps": 12, "rpe": 10] as JSON]
                    as JSON
            },
        ]
    }

    private func crowdBoard(_ exerciseID: String) -> JSON {
        let levels = ["elite", "advanced", "intermediate", "novice", "beginner"]
        return [
            "exercise_id": exerciseID,
            "rows": ([Self.sam] + Self.crowd).enumerated().map { place, person -> JSON in
                Self.named(person).merging([
                    "level": levels[place / 11], "gain_pct": 112.4 - Double(place), "gain_lb": 220 - Double(place),
                ]) { $1 }
            },
        ]
    }
}
