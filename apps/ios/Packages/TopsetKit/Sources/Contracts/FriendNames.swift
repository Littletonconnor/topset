import Foundation

/// What to call each person in a line: "Riley", or "Riley C." when another friend is a Riley too, and the whole name
/// when that is still both of them.
public struct FriendNames: Equatable, Sendable {
    /// Everyone's whole name by their first one.
    private let byFirst: [String: Set<String>]

    public init(_ names: [String]) {
        byFirst = Dictionary(grouping: names, by: Self.first).mapValues(Set.init)
    }

    public func short(_ name: String) -> String {
        let first = Self.first(name)
        let others = (byFirst[first] ?? []).subtracting([name])
        guard !others.isEmpty, let mine = Self.withInitial(name) else { return first }
        return others.contains { Self.withInitial($0) == mine } ? name : mine
    }

    private static func first(_ name: String) -> String { name.split(separator: " ").first.map(String.init) ?? name }

    /// "Riley C."; nil for someone who goes by one name.
    private static func withInitial(_ name: String) -> String? {
        let words = name.split(separator: " ")
        guard words.count > 1, let initial = words.last?.first else { return nil }
        return "\(words[0]) \(initial.uppercased())."
    }
}
