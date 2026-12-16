// Ported from packages/training/src/constraintAreas.ts.

/// A lifter's limits ("Left shoulder", "no overhead pressing") are their own
/// words, so a limit is matched by its body area to the movement patterns
/// that load it. The fit check flags each match; nothing is refused on its own.
public enum LimitRules {
    public struct Rule: Hashable, Sendable {
        /// Any of these, in any case, in the area or the note.
        public let words: [String]
        public let patterns: [String]
        /// "overhead pressing, dips or upright rows", for a limit with no match.
        public let label: String
    }

    public static let rules: [Rule] = [
        Rule(
            words: ["shoulder", "delt", "rotator"], patterns: ["vertical_push", "upright_row", "dip", "olympic"],
            label: "overhead pressing, dips or upright rows"),
        Rule(
            words: ["knee", "patell", "acl", "menisc"], patterns: ["squat", "lunge", "knee_extension"],
            label: "squats, lunges or leg extensions"),
        Rule(
            words: ["low back", "lower back", "lumbar", "spine", "disc"], patterns: ["hinge", "olympic"],
            label: "hinges or Olympic lifts"),
        Rule(words: ["elbow", "tricep"], patterns: ["elbow_extension", "dip"], label: "elbow extensions or dips"),
        Rule(words: ["wrist", "forearm"], patterns: ["wrist", "grip"], label: "wrist or grip work"),
        Rule(
            words: ["hip", "groin"], patterns: ["hip_adduction", "hip_abduction", "lunge"],
            label: "hip adduction, abduction or lunges"),
        Rule(words: ["neck"], patterns: ["neck", "shrug"], label: "neck work or shrugs"),
    ]

    /// The rule for a limit, read from its area and note; nil when none matches.
    public static func rule(area: String, note: String) -> Rule? {
        let text = "\(area) \(note)".lowercased()
        return rules.first { rule in rule.words.contains { text.contains($0) } }
    }
}
