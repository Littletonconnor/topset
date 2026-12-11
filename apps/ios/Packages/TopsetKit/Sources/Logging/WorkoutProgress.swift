import Store
import Training

/// Where the lifter is in a workout, worked out once per change: the set the
/// dock logs next, and the counts the title bar shows.
struct WorkoutProgress {
    struct Entry {
        let exercise: WorkoutExercise
        let sets: [WorkoutSet]
    }

    let entries: [Entry]
    /// The first set not yet logged, in exercise order: what "Log set" logs.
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

    /// "W" for a warm-up; working sets count from 1, ignoring warm-ups.
    static func label(of set: WorkoutSet, in sets: [WorkoutSet]) -> String {
        guard set.type != .warmup else { return "W" }
        let working = sets.filter { $0.type != .warmup }
        return String((working.firstIndex { $0.id == set.id } ?? 0) + 1)
    }

    /// "185 × 8": the figure on the Log set button.
    static func figure(of set: WorkoutSet) -> String {
        let load = set.loadLb.map(poundsText) ?? "–"
        let reps = set.reps.map(String.init) ?? "–"
        return "\(load) × \(reps)"
    }
}
