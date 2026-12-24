import Contracts
import Foundation

/// The friends a demo lifter has, as the server would send them: their week,
/// latest workouts, strength boards, a friend's page and last month. Built as
/// JSON and read back through the contract, so a field the app needs and the
/// demo lacks fails its test. Dates count from `now`, so nothing goes stale.
struct DemoFriends {
    typealias JSON = [String: Any]

    /// One person in the demo, by how the server names them.
    struct Person {
        let id: String
        let name: String
        var isMe: Bool { id == "ath_sam" }
    }

    static let sam = Person(id: "ath_sam", name: "Sam")
    static let riley = Person(id: "ath_riley", name: "Riley Chen")
    static let maya = Person(id: "ath_maya", name: "Maya Okafor")
    static let jo = Person(id: "ath_jo", name: "Jo Park")
    static let alexandra = Person(id: "ath_alexandra", name: "Alexandra Fitzgerald-Jones")
    static let theo = Person(id: "ath_theo", name: "Theo Lind")
    static let priya = Person(id: "ath_priya", name: "Priya Nair")
    static let ben = Person(id: "ath_ben", name: "Ben Ito")

    private let today: Date
    private let monday: Date
    /// The lifter's last workout on the phone.
    private let lastWorkout: String
    /// Everyone's planned workouts are done, for the full bar's page.
    let barIsFull: Bool

    init(now: Date, lastWorkout: String? = nil, barIsFull: Bool = false) {
        self.barIsFull = barIsFull
        self.lastWorkout = lastWorkout ?? "ses_sam"
        today = Calendar.iso.startOfDay(for: now)
        monday = Calendar.iso.dateInterval(of: .weekOfYear, for: now)?.start ?? today
    }

    /// Reads `json` as the contract does; nil when a field is missing or wrong.
    func read<Record: Decodable>(_ json: JSON, as type: Record.Type = Record.self) -> Record? {
        guard let data = try? JSONSerialization.data(withJSONObject: json) else { return nil }
        return Diagnostics.attempt { try WireFormat.decoder().decode(type, from: data) }
    }

    // MARK: Dates

    /// "2026-12-14", `days` after this week's Monday.
    func day(_ days: Int) -> String { Self.text(Self.date(days, after: monday)) }

    /// "2026-12", `offset` months from this one.
    func month(_ offset: Int) -> String {
        let start = Calendar.iso.dateInterval(of: .month, for: today)?.start ?? today
        return String(Self.text(Calendar.iso.date(byAdding: .month, value: offset, to: start) ?? start).prefix(7))
    }

    /// `days` before today.
    func ago(_ days: Int) -> String { Self.text(Self.date(-days, after: today)) }

    private static func date(_ days: Int, after date: Date) -> Date {
        Calendar.iso.date(byAdding: .day, value: days, to: date) ?? date
    }

    private static func text(_ date: Date) -> String { LocalDate.string(for: date, calendar: .iso) }
}

extension DemoFriends {
    // MARK: Friends

    /// Everyone's week with its bar and trail, a workout from each of three
    /// friends, the lifter's own, and two strength boards.
    var tab: FriendsTabRecord? {
        read([
            "people": [
                person(Self.sam, trained: 2, planned: barIsFull ? 3 : 4), person(Self.riley, trained: 3, planned: 4),
                person(Self.maya, trained: 3, planned: 3), person(Self.jo, trained: 1, planned: 2),
                person(Self.alexandra, trained: 0, planned: 2), person(Self.theo, trained: nil, planned: nil),
                person(Self.priya, trained: nil, planned: nil), person(Self.ben, trained: nil, planned: nil),
            ],
            "latest": [rileyWorkout, mayaWalk, joWorkout],
            "mine": [samWorkout],
            "week": weekTogether,
            "strength": [
                board(
                    "barbell-bench-press", ["intermediate", "advanced", "beginner", "novice", "elite"],
                    [3.1, 1.4, 6.2, 0, 0.8]),
                board("back-squat", ["intermediate", "intermediate", "novice"], [2.4, 0, 4.8]),
            ],
        ])
    }

    /// One friend who just joined, before either has played.
    var firstFriendTab: FriendsTabRecord? {
        read([
            "people": [person(Self.sam, trained: 1, planned: 3), person(Self.riley, trained: 1, planned: 4)],
            "latest": [], "mine": [], "strength": [],
            "week": [
                "from": day(0), "planned": 7, "distances": [JSON](),
                "plates": [Self.sam, Self.riley].map { person -> JSON in
                    ["athlete_id": person.id, "local_date": ago(0), "new_best": false]
                },
            ] as JSON,
        ])
    }

    var rileyPage: FriendPageRecord? {
        read([
            "friend": person(Self.riley, trained: 2, planned: 4), "last_month_days": 14,
            "lifts": [
                [
                    "exercise_id": "barbell-bench-press", "mine": "intermediate", "theirs": "advanced",
                    "my_gain_pct": 4.1, "their_gain_pct": 2.6, "can_race": true,
                ],
                [
                    "exercise_id": "back-squat", "mine": "intermediate", "theirs": "intermediate", "my_gain_pct": 2.4,
                    "their_gain_pct": 3.1, "can_race": true,
                ],
                ["exercise_id": "barbell-row", "mine": "novice", "theirs": "intermediate", "can_race": false],
            ],
            "workouts": [rileyWorkout],
            "record": ["won": 3, "lost": 2, "tied": 1],
            "trophies": trophies,
            "runs_together": ["runs": 2, "metres": 12_400],
        ])
    }

    /// Riley asks whether Sam ran with them yesterday.
    var runs: RunsTogetherRecord? {
        read([
            "asks": [
                [
                    "id": "rwt_demo", "from_id": Self.riley.id, "from_name": Self.riley.name, "local_date": ago(1),
                    "metres": 6437.4, "seconds": 2280,
                ]
            ],
            "links": [],
        ])
    }

    /// Last month, with an award each for three people.
    var lastMonth: FriendsMonthRecord? {
        read([
            "month": month(-1),
            "people": [
                monthOf(Self.sam, ["days": 13, "planned": 16, "strength_pct": 3.4, "new_bests": 5]),
                monthOf(Self.riley, ["days": 14, "planned": 16, "strength_pct": 2.1, "new_bests": 3]),
                monthOf(Self.maya, ["days": 12, "planned": 12, "strength_pct": 5.6, "new_bests": 7]),
                monthOf(Self.alexandra, [:]),
            ],
            "awards": [
                ["kind": "consistent", "athlete_id": Self.maya.id], ["kind": "strength", "athlete_id": Self.maya.id],
                ["kind": "bests", "athlete_id": Self.maya.id],
            ],
        ])
    }

    /// The trophies Riley and Sam each hold in the demo.
    var trophies: [JSON] {
        [
            ["kind": "plan_kept", "count": 9], ["kind": "week_won", "count": 4], ["kind": "week_together", "count": 2],
            ["kind": "duel_won", "count": 1], ["kind": "season_champion", "count": 1],
        ]
    }

    /// The names every record gives a person.
    static func named(_ person: Person) -> JSON {
        ["athlete_id": person.id, "display_name": person.name, "me": person.isMe]
    }

    private func person(_ person: Person, trained: Int?, planned: Int?) -> JSON {
        var json = Self.named(person)
        if !person.isMe { json["friends_since"] = "2026-03-02T09:00:00Z" }
        if let trained, let planned { json["week"] = ["trained": trained, "planned": planned] }
        if let lifts = Self.lifts[person.id] { json["lifts"] = lifts }
        return json
    }

    private var rileyWorkout: JSON {
        [
            "session_id": "ses_riley", "athlete_id": Self.riley.id, "display_name": Self.riley.name, "name": "Push",
            "local_date": ago(0), "minutes": 52,
            "lifts": [
                [
                    "exercise_id": "barbell-bench-press", "new_best": true,
                    "top_set": ["load_lb": 205, "reps": 6, "rpe": 8],
                ],
                ["exercise_id": "single-arm-cable-rear-delt-fly", "new_best": false],
            ],
        ]
    }

    private var mayaWalk: JSON {
        [
            "session_id": "ses_maya", "athlete_id": Self.maya.id, "display_name": Self.maya.name, "name": "Walk",
            "local_date": ago(1), "minutes": 56, "metres": 4989,
            "lifts": [["exercise_id": "walk", "new_best": false]],
        ]
    }

    private var joWorkout: JSON {
        [
            "session_id": "ses_jo", "athlete_id": Self.jo.id, "display_name": Self.jo.name, "name": "Upper",
            "local_date": ago(2), "minutes": 49,
            "lifts": [["exercise_id": "barbell-row", "new_best": false]],
        ]
    }

    /// Nine of the week's 15 workouts, or all of 14, and four people on the trail.
    private var weekTogether: JSON {
        let rest = [(Self.sam, true), (Self.jo, false), (Self.alexandra, false), (Self.alexandra, true)]
        let order =
            [
                (Self.sam, false), (Self.riley, false), (Self.maya, false), (Self.jo, false), (Self.maya, true),
                (Self.sam, false), (Self.riley, false), (Self.maya, false), (Self.riley, true),
            ] + (barIsFull ? rest + [(Self.riley, false)] : [])
        // Each person's newest is today, and the ones before it a day apart.
        let plates = order.enumerated().map { place, plate -> JSON in
            let since = order[(place + 1)...].count { $0.0.id == plate.0.id }
            return ["athlete_id": plate.0.id, "local_date": ago(since), "new_best": plate.1]
        }
        let distances = [(Self.maya, 14_800.0), (Self.sam, 10_300.0), (Self.jo, 8200.0), (Self.riley, 3700.0)]
        return [
            "from": day(0), "planned": barIsFull ? 14 : 15, "plates": plates,
            "distances": distances.map { person, metres -> JSON in ["athlete_id": person.id, "metres": metres] },
        ]
    }

    private var samWorkout: JSON {
        [
            "session_id": lastWorkout, "athlete_id": Self.sam.id, "display_name": Self.sam.name, "name": "Upper",
            "local_date": ago(1), "minutes": 58,
            "lifts": [["exercise_id": "barbell-bench-press", "new_best": true]],
        ]
    }

    /// The first few people on one lift: as many as there are levels.
    private func board(_ exerciseID: String, _ levels: [String], _ gains: [Double]) -> JSON {
        let rows = zip([Self.sam, Self.riley, Self.maya, Self.jo, Self.alexandra], zip(levels, gains)).map {
            person, figures in
            Self.named(person).merging(["level": figures.0, "gain_pct": figures.1]) { $1 }
        }
        return ["exercise_id": exerciseID, "rows": rows]
    }

    private func monthOf(_ person: Person, _ figures: JSON) -> JSON {
        Self.named(person).merging(figures) { $1 }
    }
}
