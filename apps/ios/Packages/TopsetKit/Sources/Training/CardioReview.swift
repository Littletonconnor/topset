// How a finished ride, row or class compares with the lifter's last few of the
// same kind, for the ones measured in distance: a rower's meters and 500 m time.

/// A finished piece of cardio read against the ones before it.
public struct CardioReview: Sendable, Equatable {
    /// Metres further than usual.
    public var distance: Double?
    /// Seconds faster per 500 m than usual.
    public var split: Double?

    /// Nil with fewer than two earlier ones to compare, or nothing measured.
    /// `earlier` is every one of the same kind before it, newest first.
    public init?(
        metres: Double, seconds: Double, earlier: [(metres: Double, seconds: Double)]
    ) {
        let usual = earlier.filter { $0.metres > 0 && $0.seconds > 0 }.prefix(RunReview.usualRuns)
        guard metres > 0, seconds > 0, usual.count >= RunReview.fewestToCompare else { return nil }
        let count = Double(usual.count)
        distance = metres - usual.map(\.metres).reduce(0, +) / count
        let before = usual.map { $0.seconds / $0.metres * 500 }.reduce(0, +) / count
        split = (before - seconds / metres * 500).rounded()
    }
}
