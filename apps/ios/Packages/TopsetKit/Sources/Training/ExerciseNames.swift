/// Exercise names as canonical words, so every app's spelling of one lift reads
/// the same: "Skullcrusher (EZ Bar)", "EZ-bar skull crushers" and "EZ-Bar Skull
/// Crusher" are all ["ez", "skull", "crusher"]. The port of
/// packages/training/src/exerciseNames.ts; both run the exercise-names fixture.
public enum ExerciseNames {
    /// Words that say nothing about the movement: "with", "grip".
    static let filler: Set<String> = [
        "the", "a", "an", "with", "on", "of", "and", "to", "x", "w", "using", "in", "for", "grip",
    ]

    /// Equipment and attachments: what a lift is done with, not what it is.
    public static let gear: Set<String> = [
        "barbell", "dumbbell", "cable", "machine", "hammerstrength", "kettlebell", "smith", "band", "ez", "rope",
        "trapbar", "landmine", "suspension", "plate", "bar", "vbar", "bodyweight", "sled",
    ]

    /// Words a name may say or leave out of the same lift: "Seated", "Triceps" in "Overhead Triceps Extension".
    public static let soft: Set<String> = [
        "seated", "standing", "tricep", "bicep", "bentover", "overhand", "close", "wide", "neutral", "pronated",
        "supinated", "conventional", "strict", "weighted", "alternating", "flat",
    ]

    /// Where the body is: two names that each say a different one are different lifts.
    public static let posture: Set<String> = ["seated", "standing", "lying", "kneeling", "incline", "decline"]

    /// Trailing "s" off a plural: "curls" → "curl"; "press", "plus" and short words stay.
    static func singular(_ word: String) -> String {
        guard word.count > 3, word.hasSuffix("s") else { return word }
        // "press", "plus", "axis": an s after s, u or i is not a plural.
        let before = word.dropLast().last ?? " "
        return "sui".contains(before) ? word : String(word.dropLast())
    }

    static func expand(_ word: String) -> [String] {
        ExerciseWordRules.words[word] ?? ExerciseWordRules.words[singular(word)] ?? [singular(word)]
    }

    /// The phrase rules by their first word, in order, so a word is only tried against the rules it can start.
    private static let phrasesByFirstWord = Dictionary(grouping: ExerciseWordRules.phrases) { $0.from.first ?? "" }

    static func joinPhrases(_ words: [String]) -> [String] {
        var out: [String] = []
        var at = 0
        while at < words.count {
            let rule = phrasesByFirstWord[words[at]]?.first {
                words[at...].prefix($0.from.count).elementsEqual($0.from)
            }
            if let rule {
                out += rule.to
                at += rule.from.count
            } else {
                out.append(words[at])
                at += 1
            }
        }
        return out
    }

    /// A superset tag such as "ss" or "ss1".
    static func isSupersetTag(_ word: String) -> Bool {
        word.hasPrefix("ss") && word.dropFirst(2).allSatisfy { $0.isASCII && $0.isNumber }
    }

    /// Lowercase ASCII letters and digits; anything else splits, and apostrophes drop.
    static func rawWords(_ name: String) -> [String] {
        var words: [String] = []
        var current = ""
        for scalar in name.lowercased().unicodeScalars {
            if scalar == "'" || scalar == "\u{2019}" { continue }
            if ("a"..."z").contains(scalar) || ("0"..."9").contains(scalar) {
                current.unicodeScalars.append(scalar)
            } else if !current.isEmpty {
                words.append(current)
                current = ""
            }
        }
        if !current.isEmpty { words.append(current) }
        return words
    }

    /// Lowercase canonical words: "DB Skullcrushers (EZ Bar) ∈ SS1" → ["dumbbell", "skull", "crusher", "ez"].
    public static func words(_ name: String) -> [String] {
        joinPhrases(rawWords(name).flatMap(expand)).filter { !filler.contains($0) && !isSupersetTag($0) }
    }

    /// The gear words of a catalog equipment list, each once: ["ez_bar", "bench"] → ["ez"].
    public static func equipmentGear(_ equipment: [String]) -> [String] {
        var seen: Set<String> = []
        return equipment.flatMap { words($0) }
            .filter { gear.contains($0) && seen.insert($0).inserted }
    }
}
