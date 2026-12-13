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
    /// The lifts as the page shows them: a superset's lifts together.
    let blocks: [[Entry]]
    /// The first set not yet logged, in exercise order; a superset's in rounds.
    let current: WorkoutSet?
    let loggedCount: Int
    let totalCount: Int

    init(_ workout: Workout) {
        let lifts = workout.blocks
        blocks = lifts.map { block in block.map { Entry(exercise: $0, sets: $0.orderedSets) } }
        entries = Array(blocks.joined())
        let all = entries.flatMap(\.sets)
        current = lifts.lazy.flatMap { SupersetOrder.sets(of: $0) }.first { !$0.isLogged }
        loggedCount = all.count(where: \.isLogged)
        totalCount = all.count
    }

    /// "~25 min": about how long the sets left take, at 45 s a set plus the
    /// rest after it, in steps of 5 minutes. Nil once every set is logged.
    /// One pass over the lifts already gathered, with each lift's rest looked
    /// up once, so it adds next to nothing to the page's body.
    func minutesLeft(athlete: Athlete?) -> Int? {
        guard loggedCount < totalCount else { return nil }
        let seconds = entries.reduce(0) { total, entry in
            let left = entry.sets.filter { !$0.isLogged }
            guard !left.isEmpty else { return total }
            let warmups = left.count(where: { $0.type == .warmup })
            let usual = RestPolicy.usualSeconds(after: entry.exercise, athlete: athlete)
            return total + left.count * 45 + warmups * RestPolicy.warmupSeconds + (left.count - warmups) * usual
        }
        return max(5, Int((Double(seconds) / 300).rounded()) * 5)
    }

    /// The exercise to open: the one with the next set, or nil once all are done.
    var opening: String? { current?.exercise?.id }

    /// "Lift 2 of 5": where the next set is, counting from 1.
    var liftNumber: Int? {
        guard let id = opening else { return nil }
        return entries.firstIndex { $0.exercise.id == id }.map { $0 + 1 }
    }

    func entry(_ id: String?) -> Entry? { entries.first { $0.exercise.id == id } }

    /// The lifts shown with `id`: its superset, or just itself.
    func block(of id: String?) -> [Entry]? {
        blocks.first { block in block.contains { $0.exercise.id == id } }
    }

    /// True when every lift shown with `id` has all its sets logged.
    func isBlockDone(_ id: String?) -> Bool {
        block(of: id)?.allSatisfy(\.isDone) ?? false
    }

    /// The next exercise after `id`'s lift or superset with a set left,
    /// wrapping round; nil once all are done.
    func nextOpen(after id: String?) -> Entry? {
        let skip = Set((block(of: id) ?? []).map(\.exercise.id))
        let last = block(of: id)?.last?.exercise.id ?? id
        let start = (entries.firstIndex { $0.exercise.id == last } ?? -1) + 1
        let order = entries[min(start, entries.count)...] + entries[..<min(start, entries.count)]
        return order.first { $0.next != nil && $0.exercise.id != id && !skip.contains($0.exercise.id) }
    }

    /// "W" for a warm-up; working sets count from 1, ignoring warm-ups. In
    /// a superset the lift's letter follows: "2B", "WA".
    static func label(of set: WorkoutSet, in sets: [WorkoutSet]) -> String {
        let place = set.exercise?.supersetPlace ?? ""
        guard set.type != .warmup else { return "W" + place }
        let working = sets.filter { $0.type != .warmup }
        return String((working.firstIndex { $0.id == set.id } ?? 0) + 1) + place
    }

    /// "185 × 8": a set's numbers in one line; "8 reps" while it has no weight.
    static func figure(of set: WorkoutSet) -> String {
        let reps = set.reps.map(String.init) ?? "–"
        guard let load = set.loadLb else { return set.reps == 1 ? "1 rep" : "\(reps) reps" }
        return "\(poundsText(load)) × \(reps)"
    }
}
