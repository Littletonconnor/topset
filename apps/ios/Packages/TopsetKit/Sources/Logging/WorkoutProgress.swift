import Store
import Training

/// Where the lifter is in a workout, worked out once per change: the next
/// set, which exercise is open, and the counts.
struct WorkoutProgress {
    struct Entry {
        let exercise: WorkoutExercise
        let sets: [WorkoutSet]

        /// The first set of this exercise not yet logged.
        var next: WorkoutSet? { sets.first { !$0.isLogged } }
        var loggedCount: Int { sets.count(where: \.isLogged) }
        var isDone: Bool { !sets.isEmpty && next == nil }
    }

    let entries: [Entry]
    /// The first set not yet logged, in exercise order.
    let current: WorkoutSet?
    let loggedCount: Int
    let totalCount: Int

    init(_ workout: Workout) {
        entries = workout.orderedExercises.map { Entry(exercise: $0, sets: $0.orderedSets) }
        let all = entries.flatMap(\.sets)
        current = all.first { !$0.isLogged }
        loggedCount = all.count(where: \.isLogged)
        totalCount = all.count
    }

    /// The exercise to open: the one with the next set, or nil once all are done.
    var opening: String? { current?.exercise?.id }

    /// "Lift 2 of 5": where the next set is, counting from 1.
    var liftNumber: Int? {
        guard let id = opening else { return nil }
        return entries.firstIndex { $0.exercise.id == id }.map { $0 + 1 }
    }

    func entry(_ id: String?) -> Entry? { entries.first { $0.exercise.id == id } }

    /// The next exercise after `id` with a set left, wrapping round; nil once all are done.
    func nextOpen(after id: String?) -> Entry? {
        let start = (entries.firstIndex { $0.exercise.id == id } ?? -1) + 1
        let order = entries[min(start, entries.count)...] + entries[..<min(start, entries.count)]
        return order.first { $0.next != nil && $0.exercise.id != id }
    }

    /// "W" for a warm-up; working sets count from 1, ignoring warm-ups.
    static func label(of set: WorkoutSet, in sets: [WorkoutSet]) -> String {
        guard set.type != .warmup else { return "W" }
        let working = sets.filter { $0.type != .warmup }
        return String((working.firstIndex { $0.id == set.id } ?? 0) + 1)
    }

    /// "185 × 8": a set's numbers in one line; "8 reps" while it has no weight.
    static func figure(of set: WorkoutSet) -> String {
        let reps = set.reps.map(String.init) ?? "–"
        guard let load = set.loadLb else { return set.reps == 1 ? "1 rep" : "\(reps) reps" }
        return "\(poundsText(load)) × \(reps)"
    }
}
