// A week with nothing to fix: the coach's read found nothing in the way and a
// lift went up, so the answer is to change nothing. Ported from
// packages/training/src/coachSteady.ts.

public struct CoachSteady: Codable, Hashable, Sendable {
    /// Sessions before this week that a new best has to beat.
    private static let before = 2

    /// The lift that went up, a big one first, and the set it went up to.
    public var exerciseId: String
    public var set: GoalSet
    /// How many of the program's lifts went up this week.
    public var lifts: Int
    public var cleared: CoachAnswer.Cleared

    public init(exerciseId: String, set: GoalSet, lifts: Int, cleared: CoachAnswer.Cleared) {
        self.exerciseId = exerciseId
        self.set = set
        self.lifts = lifts
        self.cleared = cleared
    }

    /// Nil when something needs fixing, or no lift went up.
    public init?(_ input: CoachInput) {
        guard CoachRead.answers(input).isEmpty else { return nil }
        let climbed = input.eachLift.compactMap { lift in
            Self.wentUp(lift, weekEnd: input.weekEnd).map { (lift: lift, set: $0) }
        }
        guard let lead = climbed.first(where: { $0.lift.compound }) ?? climbed.first else { return nil }
        self.init(
            exerciseId: lead.lift.exerciseId, set: lead.set, lifts: climbed.count,
            cleared: CoachRead(input).cleared(for: nil))
    }

    /// This week's best set when it beats the weeks before at no less weight.
    private static func wentUp(_ lift: CoachInput.Lift, weekEnd: String) -> GoalSet? {
        let from = LocalDay.adding(-StuckLift.windowDays, to: weekEnd)
        let week = LocalDay.adding(-7, to: weekEnd)
        let earlier = lift.points.filter { $0.localDate > from && $0.localDate <= week }
        let latest = lift.points.filter { $0.localDate > week && $0.localDate <= weekEnd }
        guard earlier.count >= before, let best = earlier.max(by: { $0.e1rmLb < $1.e1rmLb }),
            let now = latest.max(by: { $0.e1rmLb < $1.e1rmLb })
        else { return nil }
        return now.e1rmLb > best.e1rmLb + StuckLift.sameLb && now.set.loadLb >= best.set.loadLb ? now.set : nil
    }
}
