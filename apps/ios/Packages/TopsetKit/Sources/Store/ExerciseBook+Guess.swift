import Training

extension ExerciseBook {
    /// Equipment named in an exercise's words, checked in this order: "smith"
    /// before "machine", "plate loaded" before "plate".
    private nonisolated static let equipmentWords: [(word: String, equipment: ExerciseEquipment)] = [
        ("smith", .smithMachine), ("plate loaded", .plateLoaded), ("hammer strength", .plateLoaded),
        ("cable", .cable), ("band", .band), ("kettlebell", .kettlebell), ("kb", .kettlebell),
        ("dumbbell", .dumbbell), ("db", .dumbbell), ("barbell", .barbell), ("bb", .barbell), ("ez bar", .barbell),
        ("trap bar", .barbell), ("machine", .machine), ("bodyweight", .bodyweight),
    ]

    /// The New exercise form's first guess for a typed name: the movement,
    /// main muscle and sidedness of the closest catalog exercise, and any
    /// equipment the name says. Nil when nothing in the name points anywhere,
    /// so the form keeps what it shows.
    public nonisolated static func guess(for name: String) -> Draft? {
        let words = SearchKey.words(name)
        let text = " " + words.joined(separator: " ") + " "
        let named = equipmentWords.first { text.contains(" \($0.word) ") }?.equipment
        let match = closest(to: name, words: words)
        guard match != nil || named != nil else { return nil }
        let movement = match.flatMap(movement(of:)) ?? ExerciseMovement.guess(from: text)
        let muscle = match?.primaryMuscles.first { ExerciseMovement.muscles.contains($0) } ?? movement.muscle
        let equipment = named ?? match.flatMap(equipment(of:)) ?? .barbell
        let oneSide = ["single", "one arm", "one leg", "unilateral"].contains { text.contains(" \($0) ") }
        return Draft(
            name: name, movement: movement, muscle: muscle, equipment: equipment,
            unilateral: oneSide || match?.laterality == .unilateral,
            tracking: tracking(of: match, equipment: equipment))
    }

    /// The best catalog match for the whole name, else for the longest end of
    /// it that finds anything: "zombie squat" reads as a squat, "band
    /// hamstring curl" as a hamstring curl. One pass over the catalog, so it
    /// keeps up with typing.
    private nonisolated static func closest(to name: String, words: [String]) -> CatalogExercise? {
        let ends = words.indices.dropFirst().compactMap { start -> String? in
            let end = words[start...]
            return end.count > 1 || end[start].count > 2 ? end.joined(separator: " ") : nil
        }
        return Catalog.bestMatches(for: [name] + ends).lazy.compactMap { $0 }.first
    }

    /// The match's way of logging, unless it only logs reps because of its
    /// equipment: then the equipment the name says decides.
    private nonisolated static func tracking(of match: CatalogExercise?, equipment: ExerciseEquipment) -> Tracking {
        guard let tracking = match?.tracking, tracking != .weightReps, tracking != .reps else {
            return equipment.tracking
        }
        return tracking
    }

    private nonisolated static func movement(of exercise: CatalogExercise) -> ExerciseMovement? {
        ExerciseMovement.allCases.first { $0.pattern.icon == exercise.icon }
    }

    private nonisolated static func equipment(of exercise: CatalogExercise) -> ExerciseEquipment? {
        if let exact = ExerciseEquipment.allCases.first(where: { $0.schema.equipment == exercise.equipment.first }) {
            return exact
        }
        return exercise.loadingType == .bodyweight ? .bodyweight : nil
    }
}
