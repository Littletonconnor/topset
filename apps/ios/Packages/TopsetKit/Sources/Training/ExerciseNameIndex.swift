/// Finds the exercise another app's name means. A name splits into the movement
/// ("overhead triceps extension") and its gear ("rope"); a candidate must have
/// every movement word, and its gear decides between the variants. The port of
/// packages/training/src/exerciseNameIndex.ts, with the same whole-number scores.
public struct ExerciseNameIndex: Sendable {
    /// What the index reads of an exercise.
    public struct Entry: Sendable {
        public var name: String
        public var aliases: [String]
        public var equipment: [String]

        public init(name: String, aliases: [String], equipment: [String]) {
            self.name = name
            self.aliases = aliases
            self.equipment = equipment
        }
    }

    /// One candidate: its place in the list the index was made from, and how close it is.
    public struct Match: Sendable, Equatable {
        public let index: Int
        /// Higher is closer; 1000 and up is the same words as a name or alias.
        public let score: Int
        /// Whether the gear and every movement word agree, so only a close runner-up makes it a guess.
        public let agrees: Bool
    }

    /// Score for the very words of a name or alias, in any order.
    public static let exact = 1000
    /// A best match this far ahead of the next, with nothing against it, needs no review.
    public static let clearLead = 3

    struct Phrase: Sendable {
        let key: String
        let core: Set<String>
        let gear: Set<String>

        init(_ words: [String]) {
            var seen: Set<String> = []
            let unique = words.filter { seen.insert($0).inserted }
            key = unique.sorted().joined(separator: " ")
            core = Set(unique.filter { !ExerciseNames.gear.contains($0) })
            gear = Set(unique.filter { ExerciseNames.gear.contains($0) })
        }
    }

    struct Prepared: Sendable {
        let phrases: [Phrase]
        let gear: Set<String>
        /// Every movement word of the name and its aliases.
        let core: Set<String>
        /// Where the body is, as the exercise's own name says.
        let posture: Set<String>
    }

    private let entries: [Prepared]

    public init(_ exercises: [Entry]) {
        entries = exercises.map { exercise in
            let phrases = ([exercise.name] + exercise.aliases).map { Phrase(ExerciseNames.words($0)) }
            let gear = Set(ExerciseNames.equipmentGear(exercise.equipment)).union(phrases.flatMap(\.gear))
            let posture = (phrases.first?.core ?? []).intersection(ExerciseNames.posture)
            return Prepared(phrases: phrases, gear: gear, core: Set(phrases.flatMap(\.core)), posture: posture)
        }
    }

    /// Every exercise with all the name's movement words, best first; ties keep the list's order.
    public func rank(_ name: String) -> [Match] {
        let query = Phrase(ExerciseNames.words(name))
        guard !query.core.isEmpty else { return [] }
        var found: [Match] = []
        for (index, entry) in entries.enumerated() {
            var best: (score: Int, agrees: Bool)?
            for phrase in entry.phrases {
                guard let scored = Self.score(query, phrase, entry) else { continue }
                if best == nil || scored.score > (best?.score ?? 0) { best = scored }
            }
            if let best { found.append(Match(index: index, score: best.score, agrees: best.agrees)) }
        }
        return found.sorted { $0.score != $1.score ? $0.score > $1.score : $0.index < $1.index }
    }

    /// Whether the best match is sure: same words as a name or alias, or agreeing and clearly ahead.
    public static func isClear(_ ranked: [Match]) -> Bool {
        guard let best = ranked.first else { return false }
        let lead = ranked.count > 1 ? best.score - ranked[1].score : Int.max
        return (best.score >= exact && lead > 0) || (best.agrees && lead >= clearLead)
    }

    /// How close one phrase of a candidate is to the query, or nil when a movement word is missing.
    static func score(_ query: Phrase, _ phrase: Phrase, _ entry: Prepared) -> (score: Int, agrees: Bool)? {
        let hard = query.core.filter { !ExerciseNames.soft.contains($0) }
        let missingHard = hard.filter { !entry.core.contains($0) }.count
        guard missingHard <= (hard.count >= 3 ? 1 : 0) else { return nil }
        let missingSoft = query.core.filter { ExerciseNames.soft.contains($0) && !entry.core.contains($0) }.count
        let extraCore = phrase.core.subtracting(query.core).count
        let elsewhere = hard.filter { entry.core.contains($0) && !phrase.core.contains($0) }.count
        let extraGear = phrase.gear.subtracting(query.gear).count
        let hits = query.gear.intersection(entry.gear).count
        let misses = query.gear.count - hits
        let saysPosture = !query.core.isDisjoint(with: ExerciseNames.posture)
        let conflicts = saysPosture ? entry.posture.subtracting(query.core).count : 0
        let exact = phrase.key == query.key ? Self.exact : 0
        var score = exact + 10 * hits - 10 * misses - 10 * conflicts - 8 * missingHard
        score -= 3 * missingSoft + 3 * extraCore + 2 * elsewhere + extraGear
        let agrees = missingHard == 0 && extraCore == 0 && misses == 0 && conflicts == 0
        return (score, agrees)
    }
}
