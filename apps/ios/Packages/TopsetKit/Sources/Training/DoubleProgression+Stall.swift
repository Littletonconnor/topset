// Stalls, ported from packages/training/src/progression/stall.ts: three
// sessions in a row with no e1RM above the best of the six before them,
// counting back to the last break of more than 2 weeks. Only recent sessions
// count, so an old peak never keeps a climbing lift stalled. The second
// stall takes 5% off (10% when 2 or more reps short of the range); from the
// third the load holds and a swap next block is offered, unless the lifter
// now misses the bottom of the range there: then it drops again, once every
// three sessions.

extension DoubleProgression {
    static let stallSessions = 3
    /// Each run of 3 sessions is measured against the best of this many sessions before it.
    static let stallLookback = 6

    /// The best e1RM of an exposure's judged working sets, or nil when none estimates.
    static func bestE1rm(_ input: NextTargetInput, _ exposure: Exposure) -> Double? {
        judgedSets(exposure, scheme: input.prescription.scheme).compactMap { set in
            try? E1RM.estimate(set, tracking: input.tracking, loadingType: input.loadingType).get().e1rmLb
        }.max()
    }

    /// Past this many days between sessions, the lift is rebuilding from time
    /// away: older sessions don't count.
    static let stallLayoffDays = 14

    /// Sessions since the last layoff, newest first: a lift climbing back
    /// toward an old best is not stalled.
    private static func sinceLayoff(_ history: [Exposure]) -> ArraySlice<Exposure> {
        let gap = history.indices.dropLast().first { index in
            LocalDay.daysBetween(history[index + 1].localDate, history[index].localDate) > stallLayoffDays
        }
        return gap.map { history[...$0] } ?? history[...]
    }

    /// Stalls in a row, newest first: each run of 3 sessions with no e1RM
    /// above the 6 sessions before it since the last layoff.
    static func stallCount(_ input: NextTargetInput) -> Int {
        let bests = sinceLayoff(input.history).filter { !$0.deload }.compactMap { bestE1rm(input, $0) }
        var count = 0
        var start = 0
        while start + stallSessions < bests.count {
            let recent = bests[start..<(start + stallSessions)].max() ?? 0
            let end = min(start + stallSessions + stallLookback, bests.count)
            let before = bests[(start + stallSessions)..<end].max() ?? 0
            if recent > before { break }
            count += 1
            start += stallSessions
        }
        return count
    }

    /// The last 3 sessions were all at today's load, so a drop happens once
    /// and the next one waits for 3 new sessions.
    private static func heldForStall(_ judged: Judged) -> Bool {
        let input = judged.input
        let recent = input.history.filter { !$0.deload }.prefix(stallSessions)
        return recent.count == stallSessions
            && recent.allSatisfy { exposure in
                let sets = judgedSets(exposure, scheme: input.prescription.scheme)
                return !sets.isEmpty && liftedLoad(sets, assisted: input.isAssisted) == judged.load
            }
    }

    /// The stalled run's first sets were all the same load and reps, and the
    /// newest was rated 1 or more harder: fatigue, not a plateau.
    private static func gotHarder(_ judged: Judged) -> Bool {
        let input = judged.input
        let firsts = input.history.filter { !$0.deload }.prefix(stallSessions).map {
            judgedSets($0, scheme: input.prescription.scheme).first
        }
        guard firsts.count == stallSessions, let newest = firsts.first ?? nil, let oldest = firsts.last ?? nil
        else { return false }
        let same = firsts.allSatisfy { $0?.loadLb == newest.loadLb && $0?.reps == newest.reps }
        return same && (ratedRpe(newest) ?? 0) >= (ratedRpe(oldest) ?? 99) + 1
    }

    /// The second stall drops the load; from the third it holds and a swap is
    /// offered, or drops again on a miss. Nil otherwise.
    static func onStall(_ judged: Judged) -> NextTargetResult? {
        let input = judged.input
        let load = judged.load
        guard !input.isAssisted, load > 0 else { return nil }
        let stalls = stallCount(input)
        let sessions = stalls * stallSessions
        let minimum = Int(input.prescription.reps?.min ?? 0)
        let fewest = judged.sets.map { $0.reps ?? 0 }.min() ?? 0
        // From the third stall the load holds, unless the lifter can no longer reach the range at it.
        if stalls >= stallSessions, fewest >= minimum {
            return judged.result(
                load, .hold, "No new best in \(sessions) workouts. Same \(loadText(load)); try swapping the lift.")
        }
        // A run that got harder at the same weight drops on the first stall: more of the same only adds fatigue.
        let tired = stalls >= 1 && gotHarder(judged)
        guard stalls >= 2 || tired, heldForStall(judged) else { return nil }
        let short = minimum - fewest
        let pct = short >= 2 ? 0.1 : 0.05
        guard let dropped = Loads.lighter(load, by: pct, loadingType: input.loadingType, gym: input.gym) else {
            return nil
        }
        let because =
            tired
            ? "\(loadText(load)) × \(judged.sets.first?.reps ?? 0) got harder 3 workouts running. Dropping to \(loadText(dropped)) to recover."
            : "No new best in \(sessions) workouts. Dropping to \(loadText(dropped)) to build back."
        return judged.result(dropped, .drop, because)
    }
}

/// Stalls in a row on this lift, newest first (`stallCount` in stall.ts): 0
/// while it still sets e1RM bests. Two or more lifts stalling in one week is
/// what offers an early deload.
public func stallCount(_ input: NextTargetInput) -> Int {
    DoubleProgression.stallCount(input)
}
