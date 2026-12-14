/// Records per lift: the heaviest load done for each rep count from 1 to 10,
/// when, and what the current e1RM says those reps would take now. The same
/// math as packages/training/src/records.ts, checked by records.json.
public enum RepRecords {
    /// Rep counts the records table lists, 1 to this.
    public static let upTo = 10

    /// One set that counts: working sets only, never a warm-up.
    public struct Set: Hashable, Sendable {
        public let loadLb: Double
        public let reps: Int

        public init(loadLb: Double, reps: Int) {
            self.loadLb = loadLb
            self.reps = reps
        }
    }

    /// The heaviest set for at least `Row.reps`, on its day.
    public struct Best<Day: Comparable & Hashable & Sendable>: Hashable, Sendable {
        public let loadLb: Double
        /// Can be more than the row's count: 125 × 5 is also the 4-rep best.
        public let reps: Int
        public let day: Day
    }

    public struct Row<Day: Comparable & Hashable & Sendable>: Hashable, Sendable, Identifiable {
        public let reps: Int
        public let best: Best<Day>?
        /// The load for `reps` with none left at the e1RM, whole lb.
        public let estimateLb: Double?
        public var id: Int { reps }

        /// The best was done for exactly this many reps, not more.
        public var isExact: Bool { best?.reps == reps }
    }

    /// One row per rep count, 1 to 10. A heavier set for more reps stands for
    /// fewer; on a tie the set closer to the count wins, then the earlier day.
    public static func rows<Day: Comparable & Hashable & Sendable>(
        _ sessions: [(day: Day, sets: [Set])],
        e1rmLb: Double?
    ) -> [Row<Day>] {
        var exact = [Best<Day>?](repeating: nil, count: upTo + 1)
        for session in sessions {
            for set in session.sets where set.reps > 0 && set.loadLb > 0 {
                let count = min(set.reps, upTo)
                let candidate = Best(loadLb: set.loadLb, reps: set.reps, day: session.day)
                if better(candidate, than: exact[count]) { exact[count] = candidate }
            }
        }
        var rows: [Row<Day>] = []
        var above: Best<Day>?
        for reps in stride(from: upTo, through: 1, by: -1) {
            if let own = exact[reps], own.loadLb >= (above?.loadLb ?? 0) { above = own }
            let estimate = e1rmLb.map { roundHalfUp(E1RM.loadForReps(e1rmLb: $0, reps: reps, rir: 0)) }
            rows.append(Row(reps: reps, best: above, estimateLb: estimate))
        }
        return rows.reversed()
    }

    private static func better<Day>(_ set: Best<Day>, than other: Best<Day>?) -> Bool {
        guard let other else { return true }
        if set.loadLb != other.loadLb { return set.loadLb > other.loadLb }
        if set.reps != other.reps { return set.reps < other.reps }
        return set.day < other.day
    }
}
