// A lifter's own weekly cardio target, in minutes of every kind of cardio.

/// The minutes a lifter can aim for in a week, and what to suggest.
public enum CardioTarget {
    /// How far one tap of − or + goes.
    public static let step = 10
    public static let range = 10...900
    /// What to open on for a lifter with no cardio yet.
    static let first = 60
    /// How many full weeks a usual week is worked out from.
    public static let weeksRead = 4

    /// A usual week, to the nearest 5 minutes: the mean of the full weeks
    /// since the first one with any cardio. Nil with none.
    /// - Parameter weeks: seconds of cardio in each full week, oldest first.
    public static func usual(weeks: [Double]) -> Int? {
        let since = weeks.drop { $0 <= 0 }
        guard !since.isEmpty else { return nil }
        let minutes = since.reduce(0, +) / Double(since.count) / 60
        return max(5, Int((minutes / 5).rounded()) * 5)
    }

    /// A tenth over the usual, rounded up to a step, so it asks a little more.
    public static func suggested(usual: Int?) -> Int {
        guard let usual else { return first }
        let more = (Double(usual) * 1.1 / Double(step)).rounded(.up)
        return min(max(Int(more) * step, range.lowerBound), range.upperBound)
    }

    /// The minutes still to go, 0 once the week is there.
    public static func toGo(_ minutes: Int, of target: Int) -> Int { max(0, target - minutes) }
}
