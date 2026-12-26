/// The runs that leave a lifter's legs tired for a day, and the weekday the
/// long one usually falls on. Long is an hour or more and a quarter longer than
/// the lifter's usual run; hard is half an hour or more they called hard. No
/// study sets those cut-offs: they are Topset's own, on the careful side.
public struct TiringRuns: Equatable, Sendable {
    /// One run as this reads it.
    public struct Run: Equatable, Sendable {
        public let localDate: String
        public let seconds: Double
        public let effort: CardioEffort?

        public init(localDate: String, seconds: Double, effort: CardioEffort? = nil) {
            self.localDate = localDate
            self.seconds = seconds
            self.effort = effort
        }
    }

    /// How many days back to read: four of every weekday, today's own aside.
    public static let days = 35
    static let longSeconds = 3600.0
    static let longerThanUsual = 1.25
    static let hardSeconds = 1800.0
    /// Under this many runs in the window there is no usual to compare with.
    static let runsForUsual = 6
    static let habitWeeks = 4
    public static let habitRuns = 3

    private let today: String
    private let usual: Double?
    private let long: Set<String>
    private let hard: Set<String>

    /// - Parameter runs: the last `days` days of them, in any order. Walks aren't runs.
    public init(_ runs: [Run], today: String) {
        self.today = today
        // The average, not the middle one: with a long and a short run a week the middle one is the long one.
        let usual =
            runs.count >= Self.runsForUsual ? runs.map(\.seconds).reduce(0, +) / Double(runs.count) : nil
        self.usual = usual
        long = Set(runs.filter { Self.isLong($0.seconds, usual: usual) }.map(\.localDate))
        hard = Set(runs.filter(Self.isHard).map(\.localDate))
    }

    /// True for a run legs need a day after.
    public func isTiring(_ run: Run) -> Bool { isLong(run) || Self.isHard(run) }

    /// True when its length alone makes it tiring.
    public func isLong(_ run: Run) -> Bool { Self.isLong(run.seconds, usual: usual) }

    /// True on the day of a tiring run, already run or usual, the day after it, and the day before a usual one.
    public func isTired(on localDate: String) -> Bool {
        let before = LocalDay.adding(-1, to: localDate)
        if ran(on: localDate) || ran(on: before) { return true }
        return [before, localDate, LocalDay.adding(1, to: localDate)].contains(where: isUsualLongDay)
    }

    /// True for today or a day to come that is the lifter's usual long run day.
    public func isUsualLongDay(_ localDate: String) -> Bool {
        LocalDay.daysBetween(today, localDate) >= 0 && longRuns(onDayOf: localDate) >= Self.habitRuns
    }

    /// How many of the last four of a date's weekday had a long run: Sundays, for a Sunday.
    public func longRuns(onDayOf localDate: String) -> Int {
        // The last of that weekday, up to today: 0 to 6 days ago.
        let ago = (LocalDay.daysBetween(localDate, today) % 7 + 7) % 7
        var last = LocalDay.adding(-ago, to: today)
        // Today's may still be to come.
        if last == today, !long.contains(today) { last = LocalDay.adding(-7, to: today) }
        return (0..<Self.habitWeeks).count { long.contains(LocalDay.adding(-7 * $0, to: last)) }
    }

    private func ran(on localDate: String) -> Bool { long.contains(localDate) || hard.contains(localDate) }

    private static func isLong(_ seconds: Double, usual: Double?) -> Bool {
        seconds >= longSeconds && seconds >= (usual ?? 0) * longerThanUsual
    }

    private static func isHard(_ run: Run) -> Bool {
        run.seconds >= hardSeconds && (run.effort == .hard || run.effort == .allOut)
    }
}
