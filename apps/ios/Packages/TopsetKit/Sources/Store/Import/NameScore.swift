import Foundation

/// How sure an imported exercise name is of its catalog match. Record linkage
/// sorts pairs into three bands so a person reviews only the middle one: a
/// sure match goes in unseen, a possible one is shown with its guess, and a
/// name with nothing close becomes the lifter's own exercise.
public enum MatchBand: String, Sendable, Equatable {
    case sure
    case possible
    case none
}

/// Scores how alike two exercise names are, from 0 to 1, by their words:
/// each word is compared with the other name's closest word by Jaro-Winkler,
/// and rare words ("hack", "zercher") weigh more than common ones ("press").
struct NameScore: Sendable {
    /// At or above this, a match needs no review.
    static let sure = 0.92
    /// At or above this, a match is a guess to confirm; below, there's none.
    static let possible = 0.60
    /// Two candidates closer than this are a toss-up, so the lifter picks.
    static let tie = 0.05
    /// Words this alike count as the same word ("pulldown", "pull-down").
    static let sameWord = 0.90
    /// A name naming other equipment never scores Sure.
    static let equipmentCap = 0.91

    private let weights: [String: Double]
    private let fallbackWeight: Double

    /// The equipment words in a catalog exercise's equipment list:
    /// "smith_machine" → ["smith", "machine"], "plate_loaded_machine" → ["plate", "machine"].
    static func gear(_ equipment: [String]) -> [String] {
        equipment.flatMap(words).filter { Self.equipment.contains($0) || $0 == "plate" }
    }

    /// Words that name equipment, after abbreviations are expanded.
    static let equipment: Set<String> = [
        "barbell", "dumbbell", "cable", "machine", "kettlebell", "smith", "band", "bodyweight", "trap", "ez",
    ]

    private static let abbreviations: [String: [String]] = [
        "db": ["dumbbell"], "dbs": ["dumbbell"], "bb": ["barbell"], "kb": ["kettlebell"], "bw": ["bodyweight"],
        "ohp": ["overhead", "press"], "rdl": ["romanian", "deadlift"], "sldl": ["stiff", "leg", "deadlift"],
        "dl": ["deadlift"], "bp": ["bench", "press"], "ext": ["extension"], "dumbbells": ["dumbbell"],
        "cables": ["cable"], "machines": ["machine"], "situp": ["sit", "up"], "pullup": ["pull", "up"],
        "pushup": ["push", "up"], "chinup": ["chin", "up"],
    ]

    /// Words that carry no meaning for matching.
    private static let filler: Set<String> = ["the", "a", "with", "on", "of", "and", "to", "x"]

    init(names: [String]) {
        var counts: [String: Int] = [:]
        for name in names {
            for word in Set(Self.words(name)) { counts[word, default: 0] += 1 }
        }
        let total = Double(max(names.count, 1))
        weights = counts.mapValues { log(1 + total / Double($0)) }
        fallbackWeight = log(1 + total)
    }

    /// Lowercase words with abbreviations expanded and plurals trimmed:
    /// "DB Incline Press (Dumbbells)" → ["dumbbell", "incline", "press", "dumbbell"].
    static func words(_ name: String) -> [String] {
        ExerciseMatch.normalized(name).split(separator: " ").flatMap { part -> [String] in
            let word = String(part)
            if let expanded = abbreviations[word] { return expanded }
            if filler.contains(word) { return [] }
            if word.count > 4, word.hasSuffix("s"), !word.hasSuffix("ss") { return [String(word.dropLast())] }
            return [word]
        }
    }

    /// 0 to 1: how alike the two names are.
    func score(_ query: String, _ candidate: String) -> Double {
        score(Self.words(query), Self.words(candidate))
    }

    /// The same score for names already split by `words`. `gear` is the
    /// candidate's equipment, which its name often leaves out: "Barbell Back
    /// Squat" is the catalog's "Back Squat", done with a barbell. Gear covers
    /// the query's words but isn't required of it.
    func score(_ left: [String], _ right: [String], gear: [String] = []) -> Double {
        guard !left.isEmpty, !right.isEmpty else { return 0 }
        let forward = covered(left, by: right + gear)
        let backward = covered(right, by: left)
        var value = (forward.hit + backward.hit) / (forward.total + backward.total)
        let leftGear = Set(left).intersection(Self.equipment)
        let rightGear = Set(right + gear).intersection(Self.equipment)
        if !leftGear.isEmpty, !rightGear.isEmpty, leftGear.isDisjoint(with: rightGear) {
            value = min(value, Self.equipmentCap)
        }
        return value
    }

    /// The weighted share of `words` that have a close word in `other`.
    private func covered(_ words: [String], by other: [String]) -> (hit: Double, total: Double) {
        var hit = 0.0
        var total = 0.0
        for word in words {
            let weight = weights[word] ?? fallbackWeight
            total += weight
            let best = other.map { Self.jaroWinkler(word, $0) }.max() ?? 0
            if best >= Self.sameWord { hit += weight * best }
        }
        return (hit, total)
    }

    /// Jaro-Winkler similarity of two words, 0 to 1.
    static func jaroWinkler(_ first: String, _ second: String) -> Double {
        if first == second { return 1 }
        let left = Array(first)
        let right = Array(second)
        guard !left.isEmpty, !right.isEmpty else { return 0 }
        let window = max(max(left.count, right.count) / 2 - 1, 0)
        var leftMatched = [Bool](repeating: false, count: left.count)
        var rightMatched = [Bool](repeating: false, count: right.count)
        var matches = 0
        for index in left.indices {
            let low = max(0, index - window)
            let high = min(right.count - 1, index + window)
            guard low <= high else { continue }
            for other in low...high where !rightMatched[other] && left[index] == right[other] {
                leftMatched[index] = true
                rightMatched[other] = true
                matches += 1
                break
            }
        }
        guard matches > 0 else { return 0 }
        var transpositions = 0
        var cursor = 0
        for index in left.indices where leftMatched[index] {
            while !rightMatched[cursor] { cursor += 1 }
            if left[index] != right[cursor] { transpositions += 1 }
            cursor += 1
        }
        let count = Double(matches)
        let half = Double(transpositions) / 2
        let jaro = (count / Double(left.count) + count / Double(right.count) + (count - half) / count) / 3
        let prefix = zip(left, right).prefix(4).prefix { $0 == $1 }.count
        return jaro + Double(prefix) * 0.1 * (1 - jaro)
    }
}
