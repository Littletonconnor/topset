import Foundation

/// Finds the catalog exercise another app's name means. Strong and Hevy write
/// "Bench Press (Barbell)"; the catalog has "Barbell Bench Press" with aliases.
/// Names that match nothing become the lifter's own exercises.
struct ExerciseMatch {
    private let byName: [String: CatalogExercise]

    init(_ exercises: [CatalogExercise]) {
        var index: [String: CatalogExercise] = [:]
        // Aliases first, so an exercise's own name wins over another's alias.
        for exercise in exercises {
            for alias in exercise.aliases { index[Self.normalized(alias)] = exercise }
        }
        for exercise in exercises { index[Self.normalized(exercise.name)] = exercise }
        byName = index
    }

    func exercise(named name: String) -> CatalogExercise? {
        let (base, equipment) = Self.split(name)
        if let exact = byName[Self.normalized(name)] { return exact }
        guard let equipment else { return byName[base] }
        if let found = byName["\(equipment) \(base)"] ?? byName["\(base) \(equipment)"] { return found }
        // "Overhead Press (Barbell)": the plain name, when its equipment agrees.
        guard let plain = byName[base] else { return nil }
        let bodyweight = ["bodyweight", "weighted", "assisted"].contains(equipment)
        let agrees = plain.equipment.contains { Self.normalized($0).contains(equipment) }
        return bodyweight || agrees ? plain : nil
    }

    /// "Bench Press (Barbell)" → ("bench press", "barbell").
    static func split(_ name: String) -> (base: String, equipment: String?) {
        guard let open = name.lastIndex(of: "("), let close = name.lastIndex(of: ")"), open < close else {
            return (normalized(name), nil)
        }
        let base = normalized(String(name[..<open]))
        let equipment = normalized(String(name[name.index(after: open)..<close]))
        return (base, equipment.isEmpty ? nil : equipment)
    }

    /// Lowercase words with no punctuation: "Pull-Up" → "pull up".
    static func normalized(_ text: String) -> String {
        let spaced = text.lowercased().map { $0.isLetter || $0.isNumber ? $0 : " " }
        return String(spaced).split(separator: " ").joined(separator: " ")
    }
}
