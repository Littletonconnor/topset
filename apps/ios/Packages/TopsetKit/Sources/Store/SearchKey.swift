import Foundation

/// An exercise's name and aliases as lowercase words, for `Catalog.search`.
/// "Farmer's Carry" is ["farmers", "carry"]: apostrophes drop, and any other
/// mark between letters splits words, so "pull-up" matches "pull up".
/// Words are composed (NFC), which `hasPrefix` compares fastest: an "é"
/// typed as e plus an accent still matches.
struct SearchKey: Sendable {
    /// Exact, name starts with the query, name words, alias words.
    static let tiers = 4

    /// A search's words, read once per keystroke rather than once per exercise.
    struct Query {
        /// The words as typed, and as singulars when that differs.
        let phrases: [String]
        let stems: [String]
        let stemPhrase: String
        let initials: UInt64

        init?(_ text: String) {
            let words = SearchKey.words(text)
            guard !words.isEmpty else { return nil }
            stems = words.map(SearchKey.stem)
            stemPhrase = stems.joined(separator: " ")
            phrases = stems == words ? [stemPhrase] : [words.joined(separator: " "), stemPhrase]
            initials = SearchKey.initials(of: words)
        }
    }

    private let name: [String]
    private let namePhrase: String
    private let aliases: [[String]]
    private let phrases: Set<String>
    /// The first letters of every word in the name and aliases, as bits.
    private let initials: UInt64

    init(_ exercise: CatalogExercise) {
        name = Self.words(exercise.name)
        namePhrase = name.joined(separator: " ")
        aliases = exercise.aliases.map(Self.words)
        phrases = Set(([name] + aliases).map { $0.joined(separator: " ") })
        initials = Self.initials(of: name + aliases.joined())
    }

    /// One bit per first letter, so a row with no word starting like the
    /// query's words is skipped without comparing strings.
    private static func initials(of words: [String]) -> UInt64 {
        words.reduce(0) { bits, word in bits | 1 << UInt64((word.utf8.first ?? 0) % 64) }
    }

    static func words(_ text: String) -> [String] {
        text.precomposedStringWithCanonicalMapping.lowercased()
            .filter { $0 != "'" && $0 != "\u{2019}" }
            .split { !$0.isLetter && !$0.isNumber }
            .map(String.init)
    }

    /// A plural query word as its singular, so "dips" finds "Chest Dip":
    /// a trailing s goes, except from two-letter words and words ending in ss.
    static func stem(_ word: String) -> String {
        word.count > 2 && word.hasSuffix("s") && !word.hasSuffix("ss") ? String(word.dropLast()) : word
    }

    /// The tier this exercise lands in for the query, or nil when it doesn't match.
    func tier(for query: Query) -> Int? {
        guard query.initials & ~initials == 0 else { return nil }
        if query.phrases.contains(where: phrases.contains) { return 0 }
        if namePhrase.hasPrefix(query.stemPhrase) { return 1 }
        if Self.covers(name, query.stems) { return 2 }
        return aliases.contains { Self.covers($0, query.stems) } ? 3 : nil
    }

    /// Every wanted word starts some word of the phrase.
    static func covers(_ phrase: [String], _ wanted: [String]) -> Bool {
        wanted.allSatisfy { word in phrase.contains { $0.hasPrefix(word) } }
    }
}
