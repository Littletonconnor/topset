import Foundation

extension HistoryFile {
    /// Where each field sits in a file's rows, found from its header. Strong,
    /// Hevy and plain CSV name the same things differently.
    struct Columns: Sendable {
        let source: Source
        /// The weight column's unit, or nil when the header does not say.
        let unit: Unit?
        let date: Int
        let end: Int?
        let duration: Int?
        let workout: Int?
        let exercise: Int
        let exerciseID: Int?
        let kind: Int?
        let weight: Int?
        let reps: Int
        let rpe: Int?
        let note: Int?

        private static let pounds = ["weight_lbs", "load_lb", "weight_lb"]
        private static let kilograms = ["weight_kg"]

        init?(header: [String]) {
            let names = header.map(Self.name)
            func find(_ synonyms: [String]) -> Int? {
                names.firstIndex { synonyms.contains($0) }
            }
            guard let date = find(["date", "start_time", "started_at"]),
                let exercise = find(["exercise name", "exercise_title", "exercise"]),
                let reps = find(["reps"])
            else { return nil }
            self.date = date
            self.exercise = exercise
            self.reps = reps
            source = Self.source(of: names)
            end = find(["end_time", "ended_at"])
            duration = find(["duration"])
            workout = find(["workout name", "title", "workout"])
            exerciseID = find(["exercise_id"])
            kind = find(["set order", "set_type", "type"])
            rpe = find(["rpe"])
            note = find(["workout notes", "description", "note"])
            (weight, unit) = Self.weight(in: names)
        }

        /// "Weight (lbs)" → "weight_lbs", so bracketed units read like Hevy's.
        static func name(_ text: String) -> String {
            text.trimmingCharacters(in: .whitespaces).lowercased().replacing(" (", with: "_").replacing(")", with: "")
        }

        private static func source(of names: [String]) -> Source {
            if names.contains("set order"), names.contains("workout name") { return .strong }
            if names.contains("exercise_title") { return .hevy }
            return .csv
        }

        private static func weight(in names: [String]) -> (Int?, Unit?) {
            if let index = names.firstIndex(where: { pounds.contains($0) }) { return (index, .pounds) }
            if let index = names.firstIndex(where: { kilograms.contains($0) }) { return (index, .kilograms) }
            return (names.firstIndex(of: "weight"), nil)
        }

        /// The trimmed field at `index`, or nil when the row has none there.
        func value(_ index: Int?, in row: [String]) -> String? {
            guard let index, index < row.count else { return nil }
            let text = row[index].trimmingCharacters(in: .whitespaces)
            return text.isEmpty ? nil : text
        }
    }
}
