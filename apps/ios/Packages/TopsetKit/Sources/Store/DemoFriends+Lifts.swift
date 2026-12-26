import Contracts
import Foundation

/// Friends on the bench press: Maya shares weights, Riley doesn't, and Jo just started.
extension DemoFriends {
    static let bench = "barbell-bench-press"

    /// The lifts each friend shows.
    static let lifts = [
        riley.id: [bench, "back-squat", "barbell-row", "overhead-press", "romanian-deadlift", "lat-pulldown"],
        maya.id: [bench], jo.id: [bench],
    ]

    /// Riley's lifts as rows of the list on their page, with weights off.
    var rileyLifts: [JSON] {
        let figures: [(ago: Int, gain: Double?)] = [(0, 2.6), (2, 3.1), (3, 4.5), (4, 0), (6, nil), (9, -1.2)]
        return zip(Self.lifts[Self.riley.id] ?? [], figures).map { id, figure in
            var json: JSON = ["exercise_id": id, "last_date": ago(figure.ago)]
            if let gain = figure.gain { json["gain_pct"] = gain }
            return json
        }
    }

    var benchLifts: FriendLiftsRecord? {
        read([
            "exercise_id": Self.bench,
            "friends": [
                lift(Self.maya, ("intermediate", 6.1), days: Self.climb(from: 115, to: 135), weights: true),
                lift(Self.riley, ("advanced", 2.6), days: Self.climb(from: 190, to: 205)),
                lift(Self.jo, nil, days: [(9, 95), (2, 100)]),
            ],
        ])
    }

    /// A workout a week for 24 weeks, up 5 lb at a time, with an easy one before each step.
    private static func climb(from start: Double, to end: Double) -> [(ago: Int, load: Double)] {
        (0..<24).map { week in
            let steps = ((end - start) / 5).rounded()
            let load = start + 5 * (Double(week) / 23 * steps).rounded(.down)
            return (ago: (23 - week) * 7 + 1, load: week % 6 == 5 ? load - 10 : load)
        }
    }

    private func lift(
        _ person: Person, _ strength: (level: String, gain: Double)?, days: [(ago: Int, load: Double)],
        weights: Bool = false
    ) -> JSON {
        let first = days.first?.load ?? 1
        let read = days.map { day -> JSON in
            var json: JSON = [
                "local_date": ago(day.ago), "gain_pct": ((day.load / first - 1) * 1000).rounded() / 10,
            ]
            if weights {
                json["e1rm_lb"] = (day.load * 1.23).rounded()
                let sets: [JSON] = [5, 5, 4].map { ["load_lb": day.load, "reps": $0, "rpe": 8] }
                json["top_set"] = sets[0]
                json["sets"] = sets
            }
            return json
        }
        var json: JSON = [
            "athlete_id": person.id, "display_name": person.name, "weights": weights,
            "times": days.count { $0.ago < 28 }, "days": read,
        ]
        if let strength {
            json["level"] = strength.level
            json["gain_pct"] = strength.gain
        }
        return json
    }
}
