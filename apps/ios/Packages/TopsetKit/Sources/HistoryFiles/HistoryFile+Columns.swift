import Foundation

extension HistoryFile {
    /// Where each field sits in a file's rows, found from its header.
    /// MacroFactor, Strong, Hevy, Fitbod and plain CSV name the same things
    /// differently.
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
        /// MacroFactor logs a machine's or sled's own weight apart from the plates.
        let baseWeight: Int?
        let baseUnit: Unit?
        let reps: Int
        let rpe: Int?
        /// Reps in reserve, MacroFactor's measure; RPE is 10 − RIR.
        let rir: Int?
        let note: Int?
        /// Topset's superset letter or Hevy's superset_id: lifts sharing one were done in turn.
        let superset: Int?

        private static let pounds = ["weight_lbs", "load_lb", "weight_lb", "weight_pounds"]
        private static let kilograms = ["weight_kg", "load_kg"]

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
            // MacroFactor's "Duration" is a timed set's; "Workout Duration" is the workout's.
            duration = find(["workout duration"]) ?? find(["duration"])
            workout = find(["workout name", "title", "workout"])
            exerciseID = find(["exercise_id"])
            kind = find(["set order", "set_type", "set type", "iswarmup", "type"])
            rpe = find(["rpe"])
            rir = find(["rir"])
            note = find(["workout notes", "description", "note"])
            superset = find(["superset", "superset_id"])
            (weight, unit) = Self.weight(in: names)
            (baseWeight, baseUnit) = Self.base(in: names)
        }

        /// "Weight (lbs)" and Fitbod's "Weight(kg)" → "weight_lbs", "weight_kg",
        /// so bracketed units read like Hevy's. Quotes and a byte-order mark
        /// left around a name are dropped.
        static func name(_ text: String) -> String {
            text.trimmingCharacters(in: Self.junk).lowercased().replacing(" (", with: "_").replacing("(", with: "_")
                .replacing(")", with: "")
        }

        private static let junk = CharacterSet.whitespaces.union(CharacterSet(charactersIn: "\"\u{FEFF}"))

        private static func source(of names: [String]) -> Source {
            if names.contains("set type"), names.contains("rir") { return .macroFactor }
            if names.contains(where: { $0.hasPrefix("exercise base weight") }) { return .macroFactor }
            if names.contains("set order"), names.contains("workout name") { return .strong }
            if names.contains("exercise_title") { return .hevy }
            if names.contains("iswarmup") || names.contains("multiplier") { return .fitbod }
            return .csv
        }

        /// MacroFactor's "Exercise Base Weight (kg)", in its own unit.
        private static func base(in names: [String]) -> (Int?, Unit?) {
            guard let index = names.firstIndex(where: { $0.hasPrefix("exercise base weight") }) else {
                return (nil, nil)
            }
            let name = names[index]
            if name.hasSuffix("_kg") { return (index, .kilograms) }
            if name.hasSuffix("_lb") || name.hasSuffix("_lbs") { return (index, .pounds) }
            return (index, nil)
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
