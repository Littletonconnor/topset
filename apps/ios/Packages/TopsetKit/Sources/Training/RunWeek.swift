// A runner's weeks: how far they ran and walked each Monday to Sunday, for the
// bars on Runs and walks and the row that opens it.

/// One Monday-to-Sunday week of runs and walks.
public struct RunWeek: Hashable, Sendable, Identifiable {
    /// One run or walk: its day, distance and time, and which it was.
    public struct Outing: Hashable, Sendable {
        public var localDate: String
        public var metres: Double
        /// Nil when only the distance was logged.
        public var seconds: Double?
        public var isWalk: Bool

        public init(localDate: String, metres: Double, seconds: Double?, isWalk: Bool) {
            self.localDate = localDate
            self.metres = metres
            self.seconds = seconds
            self.isWalk = isWalk
        }
    }

    /// The week's Monday, "2026-12-21".
    public let monday: String
    public private(set) var runMetres = 0.0
    public private(set) var walkMetres = 0.0
    public private(set) var runs = 0
    public private(set) var walks = 0
    /// The time of every run and walk that has one.
    public private(set) var seconds = 0.0

    public var id: String { monday }
    public var metres: Double { runMetres + walkMetres }

    public init(monday: String) { self.monday = monday }

    /// The last `count` weeks up to the one `today` is in, oldest first. A
    /// week with nothing in it is there with zeros, so a chart keeps its gap.
    public static func last(_ count: Int, of outings: [Outing], through today: String) -> [RunWeek] {
        let thisMonday = LocalDay.weekStart(today)
        var weeks = (0..<max(count, 0)).reversed().map {
            RunWeek(monday: LocalDay.adding(-7 * $0, to: thisMonday))
        }
        for outing in outings {
            let ago = LocalDay.daysBetween(LocalDay.weekStart(outing.localDate), thisMonday) / 7
            guard ago >= 0, ago < weeks.count else { continue }
            weeks[weeks.count - 1 - ago].add(outing)
        }
        return weeks
    }

    private mutating func add(_ outing: Outing) {
        if outing.isWalk {
            walkMetres += outing.metres
            walks += 1
        } else {
            runMetres += outing.metres
            runs += 1
        }
        seconds += outing.seconds ?? 0
    }
}
