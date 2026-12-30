import Foundation
import Store
import Training

/// Where the lifter is in a workout, worked out once per change: the next
/// set, which exercise is open, and the counts.
struct WorkoutProgress {
    struct Entry {
        let exercise: WorkoutExercise
        let sets: [WorkoutSet]

        /// The first set of this exercise still to do.
        var next: WorkoutSet? { sets.first(where: \.isToDo) }
        var loggedCount: Int { sets.count(where: \.isLogged) }
        var isDone: Bool { !sets.isEmpty && next == nil }
    }

    let entries: [Entry]
    /// The lifts as the page shows them: a superset's lifts together.
    let blocks: [[Entry]]
    /// The next set to do. While the lift (or superset) last logged has sets
    /// left, it's that lift's next one, so going out of order follows the
    /// lift being worked on. Otherwise the first set still to do, in exercise
    /// order; a superset's in rounds. A warm-up passed by is never next.
    let current: WorkoutSet?
    /// The set logged most recently, by when it was logged.
    let lastLogged: WorkoutSet?
    let loggedCount: Int
    /// Every set but the warm-ups passed by, so a full count means done.
    let totalCount: Int

    init(_ workout: Workout) {
        let lifts = workout.blocks
        blocks = lifts.map { block in block.map { Entry(exercise: $0, sets: $0.orderedSets) } }
        entries = Array(blocks.joined())
        let all = entries.flatMap(\.sets)
        // On a tie the later set in the workout wins, as it was logged after.
        let last = all.reduce(nil as WorkoutSet?) { best, set in
            guard let at = set.completedAt else { return best }
            return at >= (best?.completedAt ?? .distantPast) ? set : best
        }
        let working = lifts.first { block in block.contains { $0.id == last?.exercise?.id } }
        lastLogged = last
        current =
            working.flatMap { SupersetOrder.sets(of: $0).first(where: \.isToDo) }
            ?? lifts.lazy.flatMap { SupersetOrder.sets(of: $0) }.first(where: \.isToDo)
        loggedCount = all.count(where: \.isLogged)
        totalCount = all.count { !$0.isPassed }
    }

    /// The set a check that names none logs, as VoiceOver's two-finger double tap does: the one in the card on
    /// screen, `chosen` the superset's lift tapped to do out of turn. The next set anywhere once `row` has none left.
    func toCheck(on row: ExerciseRow?, chosen: WorkoutExercise.ID?) -> WorkoutSet? {
        guard let row else { return current }
        let sets = SupersetOrder.sets(of: row.entries.map(\.exercise))
        return SupersetCard.openSet(sets, chosen: chosen, typing: nil) ?? current
    }

    /// The exercise to open: the one with the next set, or nil once all are done.
    var opening: String? { current?.exercise?.id }

    func entry(_ id: String?) -> Entry? { entries.first { $0.exercise.id == id } }

    /// The lifts shown with `id`: its superset, or just itself.
    func block(of id: String?) -> [Entry]? {
        blocks.first { block in block.contains { $0.exercise.id == id } }
    }

    /// True when no lift shown with `id` has a set left to do.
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

    /// "W" for a warm-up; working sets count from 1, ignoring warm-ups. A
    /// mini set reads "+" and a drop "↓". In a superset the lift's letter
    /// follows: "2B", "WA".
    static func label(of set: WorkoutSet, in sets: [WorkoutSet]) -> String {
        let place = set.exercise?.supersetPlace ?? ""
        switch set.type {
        case .warmup: return "W" + place
        case .mini: return "+"
        case .drop: return "↓"
        case .working, .failure:
            let working = sets.filter { $0.type.isWork }
            return String((working.firstIndex { $0.id == set.id } ?? 0) + 1) + place
        }
    }

    /// What a set is called from its label: "Set 2", "Warm-up", "Mini set" or "Drop".
    static func title(ofLabel label: String) -> String {
        switch label {
        case "+": String(localized: "Mini set")
        case "↓": String(localized: "Drop")
        case let warmUp where warmUp.hasPrefix("W"): String(localized: "Warm-up")
        default: String(localized: "Set \(label)")
        }
    }

    /// The open card's title, with its place in the lift: "Set 2 of 4",
    /// "Warm-up 1 of 3". The count is left off a set that is the only one of
    /// its kind, and off a mini or drop set.
    static func title(of set: WorkoutSet, label: String, in sets: [WorkoutSet]) -> String {
        let plain = title(ofLabel: label)
        guard set.type.isWork || set.type == .warmup else { return plain }
        let alike = sets.filter { $0.type.isWork == set.type.isWork && $0.type != .mini && $0.type != .drop }
        guard alike.count > 1, let index = alike.firstIndex(where: { $0.id == set.id }) else { return plain }
        if set.type.isWork, set.exercise?.isCircuit == true {
            return String(localized: "Round \(index + 1) of \(alike.count)")
        }
        return set.type.isWork
            ? String(localized: "Set \(index + 1) of \(alike.count)")
            : String(localized: "Warm-up \(index + 1) of \(alike.count)")
    }

    /// "185 × 8": a set's numbers in one line; "8 reps" while it has no
    /// weight; "0:45" for a hold, "70 × 40 yd" for a carry.
    static func figure(of set: WorkoutSet) -> String {
        let columns = set.exercise?.columns ?? SetColumns(tracking: .weightReps, loadMode: .weight)
        return columns.figure(of: set.input)
    }
}
