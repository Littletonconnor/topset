import Contracts
import Foundation

/// The workouts the demo's friends did: the days behind their dots, and each one opened.
extension DemoFriends {
    /// How many times each friend lifted in the 12 weeks before this one; someone not here just started.
    private static let earlierWeeks = [
        sam.id: [3, 3, 4, 4, 2, 4, 4, 3, 4, 4, 3, 4], riley.id: [3, 4, 3, 0, 2, 4, 4, 5, 4, 3, 4, 4],
        maya.id: [3, 3, 2, 3, 3, 3, 1, 0, 2, 3, 3, 3],
    ]

    func days(of person: Person, thisWeek: Int) -> [String] {
        let earlier = (Self.earlierWeeks[person.id] ?? []).enumerated().flatMap { place, times in
            [0, 1, 3, 4, 5].prefix(times).map { day((place - 12) * 7 + $0) }
        }
        return Set(earlier + (0..<thisWeek).map(ago)).sorted()
    }

    var rileyEarlier: [JSON] {
        [
            ("Pull", ["lat-pulldown", "barbell-row", "dumbbell-curl"]),
            ("Legs", ["back-squat", "romanian-deadlift", "leg-extension"]),
            ("Push", ["barbell-bench-press", "overhead-press", "dumbbell-lateral-raise"]),
            ("Pull", ["lat-pulldown", "barbell-row"]), ("Legs", ["back-squat", "leg-press"]),
        ].enumerated().map { place, workout -> JSON in
            [
                "session_id": "ses_riley_\(place)", "athlete_id": Self.riley.id, "display_name": Self.riley.name,
                "name": workout.0, "local_date": ago(2 + place * 2), "minutes": 48 + place,
                "lifts": workout.1.map { ["exercise_id": $0, "new_best": false] as JSON },
            ]
        }
    }

    var rileyWorkout: JSON {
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

    var mayaWalk: JSON {
        [
            "session_id": "ses_maya", "athlete_id": Self.maya.id, "display_name": Self.maya.name, "name": "Walk",
            "local_date": ago(1), "minutes": 56, "metres": 4989,
            "lifts": [["exercise_id": "walk", "new_best": false]],
        ]
    }

    var joWorkout: JSON {
        [
            "session_id": "ses_jo", "athlete_id": Self.jo.id, "display_name": Self.jo.name, "name": "Upper",
            "local_date": ago(2), "minutes": 49,
            "lifts": [["exercise_id": "barbell-row", "new_best": false]],
        ]
    }

    var samWorkout: JSON {
        [
            "session_id": lastWorkout, "athlete_id": Self.sam.id, "display_name": Self.sam.name, "name": "Upper",
            "local_date": ago(1), "minutes": 58,
            "lifts": [["exercise_id": "barbell-bench-press", "new_best": true]],
        ]
    }
}
