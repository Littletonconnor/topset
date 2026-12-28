import Training

/// An exercise's name, aliases and equipment as the words every app's spelling
/// comes down to (`ExerciseNames.words`), for the searches `SearchKey` can't
/// answer: "Romanian Deadlift (Barbell)" and "one hand lat pulldown" say a lift
/// Topset has with words from more than one of its names.
struct SearchWords: Sendable {
    /// A search's words, read once per keystroke rather than once per exercise.
    struct Query {
        let words: [String]
        let initials: UInt64
        /// How many words a last-resort match may lack. Two words say too little to drop one.
        let slack: Int

        init(_ text: String) {
            words = SearchWords.unique(ExerciseNames.words(text))
            initials = SearchKey.initials(of: words)
            slack = words.count < 3 ? 0 : words.count < 5 ? 1 : 2
        }
    }

    /// How far a row is from a search: the words it lacks, then how close its nearest name is.
    struct Distance: Comparable {
        let missing: Int
        let apart: Int

        static func < (one: Distance, other: Distance) -> Bool {
            (one.missing, one.apart) < (other.missing, other.apart)
        }
    }

    private let phrases: [[String]]
    private let gear: [String]
    /// Every word of the name, the aliases and the equipment.
    private let words: [String]
    private let initials: UInt64

    init(_ exercise: CatalogExercise) {
        phrases = ([exercise.name] + exercise.aliases).map { Self.unique(ExerciseNames.words($0)) }
        gear = ExerciseNames.equipmentGear(exercise.equipment)
        words = Self.unique(phrases.flatMap { $0 } + gear)
        initials = SearchKey.initials(of: words)
    }

    private static func unique(_ words: [String]) -> [String] {
        var seen: Set<String> = []
        return words.filter { seen.insert($0).inserted }
    }

    /// Whether the search says one of this lift's names, in any order, and at
    /// most adds what it is done with: "Overhead Press (Barbell)".
    func names(_ query: Query) -> Bool {
        guard !query.words.isEmpty, query.initials & ~initials == 0 else { return false }
        return phrases.contains { phrase in
            !phrase.isEmpty && phrase.count <= query.words.count && phrase.allSatisfy(query.words.contains)
                && query.words.allSatisfy { phrase.contains($0) || gear.contains($0) }
        }
    }

    /// Nil when the lift lacks more of the search's words than `slack`.
    func distance(to query: Query, slack: Int) -> Distance? {
        guard !query.words.isEmpty, (query.initials & ~initials).nonzeroBitCount <= slack else { return nil }
        var missing = 0
        for word in query.words where !words.contains(where: { $0.hasPrefix(word) }) {
            missing += 1
            if missing > slack { return nil }
        }
        let apart = phrases.map { phrase in
            let unsaid = query.words.count { word in !phrase.contains { $0.hasPrefix(word) } }
            let extra = phrase.count { word in !query.words.contains { word.hasPrefix($0) } }
            return 2 * unsaid + extra
        }
        return Distance(missing: missing, apart: apart.min() ?? 0)
    }
}
