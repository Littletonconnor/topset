/// What a widget's number means, always as a symbol and words, never colour alone.
/// Green is up or on track, orange needs attention, grey is neutral. Never red.
struct Verdict: Equatable {
    enum Tone {
        case up
        case attention
        case neutral
    }

    let tone: Tone
    let words: String

    static func up(_ words: String) -> Self { Self(tone: .up, words: words) }
    static func attention(_ words: String) -> Self { Self(tone: .attention, words: words) }
    static func neutral(_ words: String) -> Self { Self(tone: .neutral, words: words) }
}
