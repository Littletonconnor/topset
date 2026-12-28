import Contracts
import Foundation
import SwiftData
import Training

/// The one bigger question a finished week asks. The first that has something to say is asked, so what the
/// next weeks' weights come from never waits, and body weight only comes up when training has nothing to ask.
extension CheckInBuilder {
    /// Maxes to step up: asked before the coach's own fix, because the next weeks are written in percents of them.
    func newMaxes(at date: Date) -> WeekChange? {
        guard MaxDayRun.current(defaults, at: date) == nil else { return nil }
        return MaxSteps.read(context, at: date, defaults: defaults).map(WeekChange.maxes)
    }

    /// What comes after the coach's fix, before the week's other suggestion.
    func change(after read: WeekRead, at date: Date) -> WeekChange? {
        let span = DateInterval(start: read.schedule.firstDate(week: read.week), end: read.end)
        if let offer = EarlyDeload.find(
            stalledIn: span, next: (read.program, lighterWeek(after: read, at: date)), in: context, at: date,
            defaults: defaults), offer.week != nil
        {
            return .lighter(offer)
        }
        if let run = BringUpRun.current(for: read.program, defaults: defaults), run.isDone(at: date) {
            let now = BringUpResult.bests(run.after, in: context, before: date, since: run.startedAt)
            return .evenSets(
                BringUpEnd(run: run, even: run.even(read.plan), lift: BringUpResult(run, now: now).lifts.first))
        }
        // Reads a year of workouts, so only once nothing else asks.
        return OwnSetsReader(context: context, defaults: defaults).due(at: date).map(WeekChange.ownSets)
    }

    /// A weight goal to set, or one that is over.
    func weightChange(at date: Date) -> WeekChange? {
        WeightAsk.read(context, defaults: defaults, at: date).map(WeekChange.weight)
    }

    /// What a calendar week with no program asks.
    func looseChange(after span: DateInterval, at date: Date) -> WeekChange? {
        guard MaxDayRun.current(defaults, at: date) == nil else { return nil }
        return EarlyDeload.find(stalledIn: span, next: nil, in: context, at: date, defaults: defaults)
            .map(WeekChange.lighter) ?? weightChange(at: date)
    }

    /// The week after the one looked back on, or the one after that once a workout in it is done.
    private func lighterWeek(after read: WeekRead, at date: Date) -> Int {
        let next = read.week + 1
        guard date >= read.end else { return next }
        let begun = DateInterval(start: read.end, end: max(read.end, date))
        return lifted(in: begun).isEmpty ? next : next + 1
    }
}
