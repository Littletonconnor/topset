import Store
import Training

/// Where the lifter is in a workout, worked out once per change: the set the
/// dock logs next, the page each exercise is on, and the counts.
struct WorkoutProgress {
    struct Entry {
        let exercise: WorkoutExercise
        let sets: [WorkoutSet]

        /// The first set of this exercise not yet logged: what its page's dock logs.
        var next: WorkoutSet? { sets.first { !$0.isLogged } }
        var loggedCount: Int { sets.count(where: \.isLogged) }
        var isDone: Bool { !sets.isEmpty && next == nil }
    }

    /// The tag of the last page, which lists every exercise.
    static let overview = "all"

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

    /// The page to open on: the exercise of the next set, else the list.
    var openingPage: String { current?.exercise?.id ?? Self.overview }

    func entry(_ page: String) -> Entry? { entries.first { $0.exercise.id == page } }

    /// The next exercise after `page` with a set left, wrapping round; nil once all are done.
    func nextOpen(after page: String) -> Entry? {
        let start = (entries.firstIndex { $0.exercise.id == page } ?? -1) + 1
        let order = entries[min(start, entries.count)...] + entries[..<min(start, entries.count)]
        return order.first { $0.next != nil && $0.exercise.id != page }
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
