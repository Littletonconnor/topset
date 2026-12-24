/// What a block did, worked out without an AI: each lift's best set from its
/// first session in the block against its best since, for the lifts that went
/// up. Program screen shows it in the deload week and once the block ends.
public struct BlockRecap: Equatable, Sendable {
    /// One lift's sessions in the block, oldest first.
    public struct Lift: Sendable {
        /// The exercise's id, so two lifts with one name stay apart.
        public var id: String
        public var name: String
        /// Working sets of each session, oldest first; deload sessions left out by the caller.
        public var sessions: [[SetInput]]

        public init(id: String, name: String, sessions: [[SetInput]]) {
            self.id = id
            self.name = name
            self.sessions = sessions
        }
    }

    public struct Row: Equatable, Sendable, Identifiable {
        public var id: String
        public var name: String
        public var from: SetInput
        public var to: SetInput

        /// "185 × 8 → 200 × 8", or "8 → 11 reps" on a lift without weight.
        public var text: String {
            guard let fromLoad = from.loadLb, let toLoad = to.loadLb, fromLoad > 0 || toLoad > 0 else {
                return "\(from.reps ?? 0) → \(to.reps ?? 0) reps"
            }
            return "\(loadText(fromLoad)) × \(from.reps ?? 0) → \(loadText(toLoad)) × \(to.reps ?? 0)"
        }
    }

    /// The lifts that went up, the biggest gain first.
    public var rows: [Row]
    /// Lifts in the block with at least two sessions to compare.
    public var compared: Int

    /// "4 of 5 lifts went up on this program." Nil until a lift has gone up.
    public var headline: String? {
        guard compared > 0, !rows.isEmpty else { return nil }
        return compared == 1 && rows.count == 1
            ? "Your lift went up on this program." : "\(rows.count) of \(compared) lifts went up on this program."
    }

    public init(_ lifts: [Lift]) {
        var rows: [(row: Row, gain: Double)] = []
        var compared = 0
        for lift in lifts {
            let bests = lift.sessions.compactMap(Self.best)
            guard let first = bests.first, bests.count > 1 else { continue }
            compared += 1
            guard let top = bests.dropFirst().max(by: { Self.strength($0) < Self.strength($1) }),
                Self.strength(top) > Self.strength(first) + 1e-6
            else { continue }
            let gain = Self.strength(top) / max(Self.strength(first), 1) - 1
            rows.append((Row(id: lift.id, name: lift.name, from: first, to: top), gain))
        }
        self.rows = rows.sorted { $0.gain > $1.gain }.map(\.row)
        self.compared = compared
    }

    /// A session's strongest working set, by Epley; reps alone without weight.
    private static func best(_ sets: [SetInput]) -> SetInput? {
        sets.filter { $0.type != .warmup && ($0.reps ?? 0) > 0 }.max { strength($0) < strength($1) }
    }

    private static func strength(_ set: SetInput) -> Double {
        let reps = Double(set.reps ?? 0)
        guard let load = set.loadLb, load > 0 else { return reps }
        return load * (1 + reps / 30)
    }
}
