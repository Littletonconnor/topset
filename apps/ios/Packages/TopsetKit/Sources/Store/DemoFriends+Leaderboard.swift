import Contracts
import Foundation

/// The demo lifter's leaderboard: second on trophies and weeks, with the squat record and one just taken.
extension DemoFriends {
    var leaderboard: FriendLeaderboardRecord? {
        read([
            "from": day(-84),
            "people": [
                leader(
                    Self.sam,
                    won: [
                        ("week_won", 2), ("duel_won", 1), ("bingo_won", 1), ("miles_won", 1), ("relay_finished", 1),
                        ("push_ups_won", 1),
                    ],
                    weeks: "1111110111101", bests: 7),
                leader(Self.alexandra, won: [], weeks: nil, bests: nil),
                leader(Self.jo, won: [("miles_won", 1), ("hang_won", 1)], weeks: "1011010111011", bests: 6),
                leader(
                    Self.maya,
                    won: [
                        ("miles_won", 3), ("week_won", 2), ("bingo_won", 1), ("deck_won", 1), ("relay_finished", 1),
                        ("fastest_mile_won", 1),
                    ], weeks: "1111101111111", bests: 5),
                leader(Self.riley, won: [("duel_won", 3), ("most_reps_won", 2)], weeks: "1001011001000", bests: 9),
            ],
            "records": records,
            "bests": [
                best(Self.maya, Self.bench, ago: 0, (132, was: 127)),
                best(Self.jo, "barbell-row", ago: 1, (196, was: 190)),
                best(Self.riley, "deadlift", ago: 3, (405, was: 396)),
                best(Self.sam, "back-squat", ago: 5, (332, was: 322)),
                best(Self.riley, Self.bench, ago: 9, (274, was: 268)),
                best(Self.jo, "overhead-press", ago: 12, (96, was: 92)),
            ],
        ])
    }

    /// Two friends on their first day: nothing won, finished or lifted yet.
    var firstDayLeaderboard: FriendLeaderboardRecord? {
        let none = String(repeating: "0", count: 13)
        return read([
            "from": day(-84),
            "people": [Self.sam, Self.riley].map { leader($0, won: [], weeks: none, bests: 0) },
            "records": [JSON](), "bests": [JSON](),
        ])
    }

    /// The same before the lifter's last squat, when Riley held that record.
    var lastWeeksLeaderboard: FriendLeaderboardRecord? {
        guard var board = leaderboard, let squat = board.records.firstIndex(where: { $0.exerciseID == "back-squat" })
        else { return nil }
        board.records[squat].entries.swapAt(0, 1)
        board.records[squat].entries[1].value = 310
        return board
    }

    private var records: [JSON] {
        [
            lifted(
                Self.bench,
                [
                    (Self.riley, 274, (245, 4)), (Self.sam, 267, (235, 4)), (Self.jo, 185, (165, 4)),
                    (Self.maya, 132, (115, 5)),
                ]),
            lifted("back-squat", [(Self.sam, 332, (285, 5)), (Self.riley, 315, (275, 5)), (Self.jo, 240, (205, 6))]),
            lifted("deadlift", [(Self.riley, 405, (365, 4)), (Self.sam, 390, (355, 3))]),
            lifted("overhead-press", [(Self.sam, 158, (140, 4)), (Self.riley, 151, (135, 4)), (Self.jo, 96, (85, 4))]),
            record("pull_ups", [entry(Self.maya, 14), entry(Self.sam, 11)]),
            record(
                "most_added",
                [
                    entry(Self.jo, 45, ["exercise_id": "deadlift"]), entry(Self.sam, 20, ["exercise_id": "back-squat"]),
                ]),
            record(
                "fastest_mile",
                [
                    entry(Self.jo, 402, ["local_date": ago(7)]), entry(Self.maya, 438, ["local_date": ago(14)]),
                    entry(Self.sam, 451, ["local_date": ago(10)]),
                ], hidden: []),
            record(
                "longest_outing",
                [
                    entry(Self.maya, miles(8.2), ["local_date": ago(4)]),
                    entry(Self.sam, miles(5.1), ["local_date": ago(8)]),
                ], hidden: []),
        ]
    }

    /// - Parameter weeks: a 1 for each finished, oldest first.
    private func leader(_ person: Person, won: [(kind: String, count: Int)], weeks: String?, bests: Int?) -> JSON {
        var json = Self.named(person)
        json["trophies"] = won.map { trophy -> JSON in ["kind": trophy.kind, "count": trophy.count] }
        if let weeks { json["weeks"] = weeks.map { $0 == "1" } }
        if let bests { json["new_bests"] = bests }
        return json
    }

    private func lifted(_ exerciseID: String, _ lifters: [(who: Person, max: Double, set: (load: Double, reps: Int))])
        -> JSON
    {
        let entries = lifters.map { lifter in
            entry(
                lifter.who, lifter.max,
                ["set": ["load_lb": lifter.set.load, "reps": lifter.set.reps, "rpe": 9] as JSON])
        }
        return record("lift", entries).merging(["exercise_id": exerciseID]) { $1 }
    }

    private func record(_ kind: String, _ entries: [JSON], hidden: [Person] = [Self.alexandra]) -> JSON {
        ["kind": kind, "entries": entries, "private": hidden.map(\.id)]
    }

    private func entry(_ person: Person, _ value: Double, _ more: JSON = [:]) -> JSON {
        ["athlete_id": person.id, "value": value].merging(more) { $1 }
    }

    private func best(_ person: Person, _ exerciseID: String, ago days: Int, _ max: (now: Double, was: Double)) -> JSON
    {
        [
            "athlete_id": person.id, "exercise_id": exerciseID, "local_date": ago(days), "e1rm_lb": max.now,
            "was_lb": max.was,
        ]
    }
}
