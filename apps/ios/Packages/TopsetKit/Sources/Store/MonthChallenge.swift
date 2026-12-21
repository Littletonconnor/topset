import Foundation

/// Your month's challenge: train a number of days this month, sized from
/// what you trained in the months before. Topset sets it with no AI and no
/// friends: Easy is your recent monthly average, Challenging one day more and
/// Stretch three more, never under 4 days or past the month's own length.
public struct MonthChallenge: Equatable, Sendable {
    public enum Size: String, CaseIterable, Sendable, Identifiable {
        case easy, challenging, stretch
        public var id: Self { self }
        var extra: Int {
            switch self {
            case .easy: 0
            case .challenging: 1
            case .stretch: 3
            }
        }
    }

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
    public init?(before: [Int], done: Int, daysInMonth: Int, size: Size) {
        let counted = before.prefix(Self.monthsCounted)
        guard !counted.isEmpty else { return nil }
        let average = Int((Double(counted.reduce(0, +)) / Double(counted.count)).rounded())
        target = min(daysInMonth, max(Self.fewestDays, average + size.extra))
        self.done = done
    }
}
