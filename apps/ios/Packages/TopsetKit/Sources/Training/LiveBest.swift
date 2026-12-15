/// A new best found the moment a set is logged, so the workout can mark it
/// while the lifter is still at the bar. It reads the same estimated 1RM
/// the workout summary and History use, with three rules that keep the
/// moment rare and true:
///
/// - It beats every earlier session's best by at least 1%, so rounding
///   never makes a record.
/// - Working sets only, and never while the lift is still finding its
///   weight or the first time it is logged (that sets the bar).
/// - A jump of more than 15% may be a typo: it is still a best, but quiet,
///   so the tag shows without the fanfare.
public struct LiveBest: Hashable, Sendable {
    /// Where the best set sits in the sets given.
    public let setIndex: Int
    public let e1rmLb: Double
    /// How far it beats the old best.
    public let upLb: Double
    /// Over 15% above the old best: tagged, never celebrated.
    public let isQuiet: Bool

    public init(setIndex: Int, e1rmLb: Double, upLb: Double, isQuiet: Bool) {
        self.setIndex = setIndex
        self.e1rmLb = e1rmLb
        self.upLb = upLb
        self.isQuiet = isQuiet
    }

    /// A best has to clear the old one by this much.
    public static let margin = 1.01
    /// Past this, a best may be a typo.
    public static let typoJump = 1.15

    /// The lift's best set so far today, if it beats every earlier session.
    /// - Parameters:
    ///   - sets: today's logged sets of the lift, warm-ups included (they never count).
    ///   - previousBestLb: the best estimated 1RM from before this workout; nil the first time.
    ///   - isCalibrating: the lift is still finding its weight.
    public static func find(
        sets: [SetInput],
        traits: ExerciseTraits,
        previousBestLb: Double?,
        isCalibrating: Bool
    ) -> LiveBest? {
        guard !isCalibrating, let previousBestLb, previousBestLb > 0,
            let best = E1RM.best(sets, tracking: traits.tracking, loadingType: traits.loadingType),
            best.e1rmLb >= previousBestLb * margin
        else { return nil }
        return LiveBest(
            setIndex: best.setIndex,
            e1rmLb: best.e1rmLb,
            upLb: best.e1rmLb - previousBestLb,
            isQuiet: best.e1rmLb > previousBestLb * typoJump
        )
    }
}
