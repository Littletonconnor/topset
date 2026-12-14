import Foundation

/// Putting a lift's sets in another order: drag one onto another, or Move up
/// and Move down from its menu. A set stays with its lift; the numbers the
/// table shows follow the new order.
extension WorkoutLog {
    /// Moves a set to just before `target`, or to the end of its lift when
    /// `target` is nil. A target on another lift, or the set itself, changes nothing.
    public func moveSet(_ set: WorkoutSet, before target: WorkoutSet?) {
        guard let exercise = set.exercise, let workout = exercise.workout else { return }
        if let target, target.id == set.id || target.exercise?.id != exercise.id { return }
        let rest = exercise.orderedSets.filter { $0.id != set.id }
        let index = target.flatMap { target in rest.firstIndex { $0.id == target.id } } ?? rest.count
        let order = Self.reordered(rest, inserting: set, at: index)
        guard order.map(\.id) != exercise.orderedSets.map(\.id) else { return }
        for (place, each) in order.enumerated() { each.position = place + 1 }
        commit(workout)
    }

    /// Moves a set into `target`'s place, as a drag and drop does: dragged
    /// down it lands just after the target, dragged up just before it.
    public func moveSet(_ set: WorkoutSet, onto target: WorkoutSet) {
        guard let sets = set.exercise?.orderedSets,
            let from = sets.firstIndex(where: { $0.id == set.id }),
            let to = sets.firstIndex(where: { $0.id == target.id })
        else { return }
        moveSet(set, before: from < to ? (sets.indices.contains(to + 1) ? sets[to + 1] : nil) : target)
    }

    /// Moves a set one place up (-1) or down (+1) in its lift; past either end changes nothing.
    public func moveSet(_ set: WorkoutSet, by offset: Int) {
        guard let sets = set.exercise?.orderedSets, let index = sets.firstIndex(where: { $0.id == set.id }) else {
            return
        }
        let to = index + offset
        guard sets.indices.contains(to) else { return }
        // Before the set now at `to` going up; before the one after it going down.
        let target = offset < 0 ? sets[to] : sets.indices.contains(to + 1) ? sets[to + 1] : nil
        moveSet(set, before: target)
    }

    private static func reordered(_ sets: [WorkoutSet], inserting set: WorkoutSet, at index: Int) -> [WorkoutSet] {
        var order = sets
        order.insert(set, at: min(max(index, 0), order.count))
        return order
    }
}
