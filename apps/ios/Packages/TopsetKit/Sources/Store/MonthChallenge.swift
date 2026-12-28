import Foundation

/// Your month's challenge: train a number of days this month, one more than
/// the average of the months before. Topset sets it with no AI and no
/// friends, never under 4 days or past the month's own length.
public struct MonthChallenge: Equatable, Sendable {
    /// Months before this one that set the target.
    public static let monthsCounted = 3
    static let fewestDays = 4

    public let target: Int
    public let done: Int
    public var reached: Bool { done >= target }

    /// - Parameters:
    ///   - before: days trained in each month before this one, newest first,
    ///     counting only months since the first workout; nil with none.
    ///   - done: days trained so far this month.
    ///   - daysInMonth: the month's length, the most it can ask.
    public init?(before: [Int], done: Int, daysInMonth: Int) {
        let counted = before.prefix(Self.monthsCounted)
        guard !counted.isEmpty else { return nil }
        let average = Int((Double(counted.reduce(0, +)) / Double(counted.count)).rounded())
        target = min(daysInMonth, max(Self.fewestDays, average + 1))
        self.done = done
    }
}
