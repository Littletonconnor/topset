// What a weekly check-in reads from the running program's slots, with the
// same rules the block check-in uses: each muscle's keep, add or remove from
// its lifts since a date, the edits that move a muscle's weekly sets, and how
// much harder the same weights felt this week.

public enum CheckInSignals {
    /// Keep, add or remove for each muscle group, from its lifts' sessions since `start` ("2026-12-07").
    public static func answers(
        _ slots: [ReviewSlot], since start: String, experience: Experience
    ) -> [MuscleGroup: MuscleAnswer] {
        var signals: [MuscleGroup: [LiftSignals]] = [:]
        for slot in slots {
            guard let group = slot.group else { continue }
            signals[group, default: []].append(LiftSignals(slot, start: start, experience: experience))
        }
        return signals.mapValues(BlockVolume.answer)
    }

    /// The edits that move a group's weekly sets by `change`, one set at a time
    /// to the slot moved least, never past 10 sets of it in a session.
    public static func edits(_ slots: [ReviewSlot], group: MuscleGroup, change: Int) -> [NextBlock.Edit] {
        guard change != 0 else { return [] }
        return BlockVolume.spread(slots, group, wanted: change)
    }

    /// The newest session's first judged set, if it is on or after `start`,
    /// rated against the latest earlier session at the same load × reps:
    /// +1 is a rep harder. Nil without such a pair.
    public static func ratingShift(_ slot: ReviewSlot, since start: String) -> Double? {
        let scheme = slot.scheme ?? .straight
        let firsts: [FirstSet] = slot.history.filter { !$0.deload }
            .compactMap { exposure in
                guard let set = DoubleProgression.judgedSets(exposure, scheme: scheme).first,
                    let rpe = DoubleProgression.ratedRpe(set), let reps = set.reps
                else { return nil }
                return FirstSet(date: exposure.localDate, load: set.loadLb ?? 0, reps: reps, rpe: rpe)
            }
        guard let newest = firsts.first, newest.date >= start else { return nil }
        let before = firsts.dropFirst().first { $0.load == newest.load && $0.reps == newest.reps && $0.date < start }
        return before.map { newest.rpe - $0.rpe }
    }

    /// A session's first judged set.
    private struct FirstSet {
        let date: String
        let load: Double
        let reps: Int
        let rpe: Double
    }
}
