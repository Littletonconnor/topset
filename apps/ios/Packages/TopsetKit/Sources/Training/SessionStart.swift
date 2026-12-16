// Adjustments as a lift's session starts, ported from
// packages/training/src/progression/sessionStart.ts: a lighter first load
// after weeks away, and an offer of a lighter day when the first working
// set felt much harder than the lift's e1RM predicts. Shared fixture:
// session-start.json.

public enum SessionStart {
    static let layoffFreeDays = 28
    static let maxLayoffDrop = 0.2
    static let offDayPoints = 2.0
    static let offDayDrop = 0.05
    /// A rating this low or lower is "4 or more reps left", not an exact count.
    static let openEndedRpe = 6.0

    /// The first load after time away: nothing for 4 weeks, then 1% a week
    /// (2% from age 65), at most 20%, rounded down. An assisted lift gets
    /// that much more help instead, rounded up.
    public static func afterLayoff(
        _ loadLb: Double,
        dates: (last: String, today: String),
        age: Int? = nil,
        kit: InSession.Kit
    ) -> InSession.Load {
        let days = LocalDay.daysBetween(dates.last, dates.today)
        guard days > layoffFreeDays else { return InSession.Load(loadLb: loadLb, because: nil) }
        let rate = (age ?? 0) >= 65 ? 0.02 : 0.01
        let pct = min(rate * Double(days - layoffFreeDays) / 7, maxLayoffDrop)
        if kit.assisted {
            let more = Loads.snap(loadLb * (1 + pct), loadingType: kit.loadingType, gym: kit.gym, mode: .up)
            guard more > loadLb else { return InSession.Load(loadLb: loadLb, because: nil) }
            return InSession.Load(
                loadLb: more, because: clip("\(days / 7) weeks since last time. Assist up to \(loadText(more))."))
        }
        guard let lighter = Loads.lighter(loadLb, by: pct, loadingType: kit.loadingType, gym: kit.gym) else {
            return InSession.Load(loadLb: loadLb, because: nil)
        }
        return InSession.Load(
            loadLb: lighter, because: clip("\(days / 7) weeks since last time. Starting at \(loadText(lighter))."))
    }

    /// True when a lift last done on `last` comes back after enough time off
    /// to start lighter: more than 4 weeks.
    public static func isBack(last: String, today: String) -> Bool {
        LocalDay.daysBetween(last, today) > layoffFreeDays
    }

    /// The RPE a set should feel at for this e1RM, from the e1RM formula; never above 10.
    public static func expectedRpe(e1rmLb: Double, loadLb: Double, reps: Int) -> Double {
        min(10, 10 - (30 * e1rmLb / loadLb - 30 - Double(reps)))
    }

    /// A first working set 2 or more RPE points harder than the e1RM
    /// predicts offers a lighter day: 5% off the planned load for the sets
    /// still to come. Nil when the set felt as expected. Warm-ups are never
    /// rated, so they never offer. Never on an assisted lift, whose e1RM is
    /// not about the help it gets.
    public static func offDayOffer(
        plannedLb: Double,
        e1rmLb: Double,
        firstSet: InSession.Rated,
        kit: InSession.Kit
    ) -> InSession.Load? {
        // 6 and below mean 4 or more reps left: open-ended, so never a sign of a heavy day.
        guard !kit.assisted, let rpe = firstSet.rpe, rpe > openEndedRpe, firstSet.loadLb > 0,
            rpe - expectedRpe(e1rmLb: e1rmLb, loadLb: firstSet.loadLb, reps: firstSet.reps) >= offDayPoints
        else { return nil }
        guard let lighter = Loads.lighter(plannedLb, by: offDayDrop, loadingType: kit.loadingType, gym: kit.gym)
        else { return nil }
        return InSession.Load(
            loadLb: lighter, because: clip("First set felt heavier than usual. A lighter day: \(loadText(lighter))."))
    }
}
