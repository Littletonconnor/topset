import Foundation

extension SessionRecord {
    /// What both sides knew before this phone's latest changes, when the answer
    /// to a save never came: `agreed`, and those sets of the unanswered saves
    /// that `self`, the server's copy, holds. A set the server has was heard,
    /// so one missing here since was taken back here, not logged elsewhere. One
    /// the server lacks was never heard, and isn't taken for deleted.
    public func heard(of unanswered: [SessionRecord], agreed: SessionRecord?) -> SessionRecord? {
        let held = Dictionary(exercises.flatMap(\.sets).map { ($0.id, $0) }) { first, _ in first }
        var base = agreed
        // A set the server has as it was agreed, or as one of the saves had it, was heard no later than that.
        var settled = Set(
            (agreed?.exercises.flatMap(\.sets) ?? []).filter { held[$0.id]?.trained == $0.trained }.map(\.id))
        for sent in unanswered {
            var known = base ?? sent.withoutLifts
            var isHeard = false
            for lift in sent.exercises {
                for set in lift.sets where !settled.contains(set.id) {
                    guard let theirs = held[set.id] else { continue }
                    isHeard = true
                    if theirs.trained == set.trained { settled.insert(set.id) }
                    known.keep(set, in: lift)
                }
            }
            if isHeard { base = known }
        }
        return base
    }

    private var withoutLifts: SessionRecord {
        var copy = self
        copy.exercises = []
        return copy
    }

    private mutating func keep(_ set: LoggedSetRecord, in lift: SessionExerciseRecord) {
        guard let index = exercises.firstIndex(where: { $0.id == lift.id }) else {
            var added = lift
            added.sets = [set]
            return exercises.append(added)
        }
        if let place = exercises[index].sets.firstIndex(where: { $0.id == set.id }) {
            exercises[index].sets[place] = set
        } else {
            exercises[index].sets.append(set)
        }
    }
}
