/// When a lifter usually starts: the middle one of their last workouts, on
/// weekdays and on weekends, so one late night doesn't move it.
public struct UsualStart: Equatable, Sendable {
    /// The local time one workout started.
    public struct Start: Hashable, Sendable {
        /// Minutes after midnight.
        public let minutes: Int
        public let isWeekend: Bool
        /// "2026-12-04".
        public let day: String

        public init(minutes: Int, isWeekend: Bool, day: String) {
            self.minutes = minutes
            self.isWeekend = isWeekend
            self.day = day
        }
    }

    /// How many workouts the middle is taken from, and the fewest that have one.
    static let counted = 6
    static let fewest = 3
    /// Starts further apart than this have no usual time worth asking about.
    static let widest = 180
    /// A new middle has to be this far from the old one to replace it.
    static let moves = 30
    /// Said to the nearest quarter of an hour.
    static let step = 15
    /// Time to pack and get there.
    static let lead = 30

    /// Minutes after midnight.
    public let weekday: Int
    public let weekend: Int
    /// The starts agree well enough to offer a reminder.
    public let isSteady: Bool
    /// The starts behind the weekday time, oldest first.
    public let shown: [Start]

    /// - Parameters:
    ///   - starts: newest first.
    ///   - before: the times in use until now, which only a real change replaces.
    public init?(_ starts: [Start], before: (weekday: Int, weekend: Int)? = nil) {
        guard starts.count >= Self.fewest else { return nil }
        func own(_ isWeekend: Bool) -> [Start] {
            let own = starts.filter { $0.isWeekend == isWeekend }
            return Array((own.count >= Self.fewest ? own : starts).prefix(Self.counted))
        }
        let (weekdays, weekends) = (own(false), own(true))
        weekday = Self.keep(before?.weekday, or: Self.middle(weekdays))
        weekend = Self.keep(before?.weekend, or: Self.middle(weekends))
        isSteady = Self.spread(weekdays) <= Self.widest && Self.spread(weekends) <= Self.widest
        shown = weekdays.reversed()
    }

    /// When to remind for a start, in minutes after midnight.
    public static func reminder(for start: Int) -> Int { max(0, start - lead) }

    private static func middle(_ starts: [Start]) -> Int {
        let sorted = starts.map(\.minutes).sorted()
        let middle = Double(sorted[sorted.count / 2])
        return min(Int((middle / Double(step)).rounded()) * step, 24 * 60 - step)
    }

    private static func spread(_ starts: [Start]) -> Int {
        let minutes = starts.map(\.minutes)
        return (minutes.max() ?? 0) - (minutes.min() ?? 0)
    }

    private static func keep(_ before: Int?, or now: Int) -> Int {
        guard let before, abs(before - now) < moves else { return now }
        return before
    }
}
