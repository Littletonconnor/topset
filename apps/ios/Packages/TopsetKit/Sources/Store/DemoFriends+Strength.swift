import Foundation

/// Everyone's levels and gains on the lifts the demo friends share, for the rack on a lift's page.
extension DemoFriends {
    var strength: [JSON] {
        [
            board(
                "barbell-bench-press", ["intermediate", "advanced", "beginner", "novice", "elite"],
                [3.1, 1.4, 6.2, 0, 0.8]),
            board("back-squat", ["intermediate", "intermediate", "novice"], [2.4, 0, 4.8]),
            board(
                "romanian-deadlift", ["intermediate", "intermediate", "intermediate", "advanced"], [5, 3.6, 4, 2]),
        ]
    }

    /// A lift without levels: gains alone.
    var gains: [JSON] { [board("leg-press", [], [8.8, 6.1, 11.4])] }

    private func board(_ exerciseID: String, _ levels: [String], _ gains: [Double]) -> JSON {
        let people = [Self.sam, Self.riley, Self.maya, Self.jo, Self.alexandra]
        let rows = zip(people, gains).enumerated().map { place, row -> JSON in
            var json = Self.named(row.0).merging(["gain_pct": row.1]) { $1 }
            // Jo keeps weights private.
            if row.0.id != Self.jo.id { json["gain_lb"] = (row.1 * 2.4).rounded() }
            if levels.indices.contains(place) { json["level"] = levels[place] }
            return json
        }
        return ["exercise_id": exerciseID, "rows": rows]
    }
}
