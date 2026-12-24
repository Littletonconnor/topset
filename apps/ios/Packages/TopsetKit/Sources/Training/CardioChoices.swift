// The four kinds of cardio at the top of the Cardio sheet. They start as the
// runs and walks and become the lifter's own as they do other kinds.

/// The lifter's four kinds in the order they show, and the ones done, newest first.
public struct CardioChoices: Codable, Equatable, Sendable {
    public private(set) var tiles: [CardioActivity]
    /// Every kind done, the latest first.
    public private(set) var recent: [CardioActivity]

    /// The same four for everyone at first.
    public static let first: [CardioActivity] = [.outdoorRun, .outdoorWalk, .treadmillRun, .treadmillWalk]

    public init(last: CardioActivity? = nil) {
        tiles = Self.first
        recent = []
        if let last { choose(last) }
    }

    /// The kind done last, which has the outline.
    public var last: CardioActivity? { recent.first }

    /// The two kinds the Train tab starts in one tap: the last two done, and
    /// the first tiles until there are two. In the tiles' order, so starting
    /// one never swaps the pair under the lifter's thumb.
    public var latestTwo: [CardioActivity] {
        let latest = Set((recent + tiles.filter { !recent.contains($0) }).prefix(2))
        return tiles.filter(latest.contains)
    }

    /// Every other kind in the list's order, by group. A group whose kinds are all above is left out.
    public var others: [(group: CardioActivity.Group, kinds: [CardioActivity])] {
        CardioActivity.Group.allCases.compactMap { group in
            let kinds = CardioActivity.allCases.filter { $0.group == group && !tiles.contains($0) }
            return kinds.isEmpty ? nil : (group, kinds)
        }
    }

    /// Notes one done. A kind that wasn't among the four takes the place of the
    /// one left longest; the others stay where they are, so a tap by habit still lands.
    public mutating func choose(_ kind: CardioActivity) {
        if !tiles.contains(kind) {
            let leaving = tiles.indices.max { age(tiles[$0], at: $0) < age(tiles[$1], at: $1) }
            if let leaving { tiles[leaving] = kind }
        }
        recent.removeAll { $0 == kind }
        recent.insert(kind, at: 0)
    }

    /// How long a tile has been left: its place in `recent`, and one never done is older than any, the last first.
    private func age(_ kind: CardioActivity, at index: Int) -> Int {
        recent.firstIndex(of: kind) ?? CardioActivity.allCases.count + index
    }
}
