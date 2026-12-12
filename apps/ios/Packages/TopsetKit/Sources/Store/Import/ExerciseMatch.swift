import Foundation

/// Finds the catalog exercise another app's name means. Strong and Hevy write
/// "Bench Press (Barbell)"; the catalog has "Barbell Bench Press" with aliases.
/// An exact name or alias is a sure match; anything else is scored by its
/// words and lands in one of three bands (`MatchBand`).
struct ExerciseMatch {
    /// Where one imported name landed, and the exercise it most likely means.
    struct Result: Equatable {
        var band: MatchBand
        var exercise: CatalogExercise?
        var score: Double
    }

    private let byName: [String: CatalogExercise]
    /// Each exercise with its name and aliases already split into words.
    private let entries: [(exercise: CatalogExercise, names: [[String]], gear: [String])]
    private let scorer: NameScore

    init(_ exercises: [CatalogExercise]) {
        var index: [String: CatalogExercise] = [:]
        // Aliases first, so an exercise's own name wins over another's alias.
        for exercise in exercises {
            for alias in exercise.aliases { index[Self.normalized(alias)] = exercise }
        }
        for exercise in exercises { index[Self.normalized(exercise.name)] = exercise }
        byName = index
        entries = exercises.map { exercise in
            (exercise, ([exercise.name] + exercise.aliases).map(NameScore.words), NameScore.gear(exercise.equipment))
        }
        scorer = NameScore(names: exercises.flatMap { [$0.name] + $0.aliases })
    }

    /// Sure for an exact name or alias, or a clear best score of 0.92 or more;
    /// Possible, with the best guess, from 0.60 or for a near tie; else none.
    func classify(_ name: String) -> Result {
        if let exact = exercise(named: name) { return Result(band: .sure, exercise: exact, score: 1) }
        let ranked = scored(name)
        guard let best = ranked.first, best.score >= NameScore.possible else {
            return Result(band: .none, exercise: nil, score: ranked.first?.score ?? 0)
        }
        let runnerUp = ranked.dropFirst().first?.score ?? 0
        let clear = best.score - runnerUp >= NameScore.tie
        let band: MatchBand = best.score >= NameScore.sure && clear ? .sure : .possible
        return Result(band: band, exercise: best.exercise, score: best.score)
    }

    /// The closest exercises to a name, best first, for the "Which exercise" list.
    func candidates(for name: String, limit: Int = 6) -> [CatalogExercise] {
        scored(name).prefix(limit).filter { $0.score > 0 }.map(\.exercise)
    }

    private func scored(_ name: String) -> [(exercise: CatalogExercise, score: Double)] {
        let words = NameScore.words(name)
        return entries.map { entry in
            (entry.exercise, entry.names.map { scorer.score(words, $0, gear: entry.gear) }.max() ?? 0)
        }
        .sorted { $0.score > $1.score }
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
