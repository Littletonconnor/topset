import Foundation
import Store
import Training

/// One lift or superset in the strip, with its place: a lift on its own, or a superset's
/// lifts. Keyed by its first lift, so moving it keeps its card.
struct ExerciseRow: Identifiable {
    let id: WorkoutExercise.ID
    let index: Int
    let entries: [WorkoutProgress.Entry]

    /// The sets the strip ticks under the drawing: working sets only, never a warm-up.
    var workingSets: [WorkoutSet] { entries.flatMap(\.sets).filter { $0.type.isWork } }

    /// The set the page asks about: of those whose weight looks mistyped, the one logged last.
    var askedAbout: WorkoutSet? {
        entries.flatMap(\.sets).filter(\.loadInDoubt)
            .max { ($0.completedAt ?? .distantPast) < ($1.completedAt ?? .distantPast) }
    }

    /// Every working set logged: the strip's check, matching its ticks. An
    /// unlogged warm-up doesn't hold it back.
    var isDone: Bool {
        let sets = workingSets
        return !sets.isEmpty && sets.allSatisfy(\.isLogged)
    }

    static func rows(_ blocks: [[WorkoutProgress.Entry]]) -> [ExerciseRow] {
        // A HIIT workout's moves are done in turn too, but each has a page of its own.
        let pages = blocks.flatMap { block in
            block.first?.exercise.isCircuit == true ? block.map { [$0] } : [block]
        }
        return pages.indices.compactMap { index in
            pages[index].first.map { ExerciseRow(id: $0.exercise.id, index: index, entries: pages[index]) }
        }
    }

    /// The row `step` places from `id`'s (1 the next, -1 the one before), or nil past either end.
    static func neighbour(of id: ID?, in rows: [ExerciseRow], step: Int) -> ExerciseRow? {
        guard let index = rows.firstIndex(where: { $0.id == id }), rows.indices.contains(index + step) else {
            return nil
        }
        return rows[index + step]
    }

    /// True when `id`'s row sits right before or after `other`'s.
    static func isNeighbour(_ id: ID, of other: ID?, in rows: [ExerciseRow]) -> Bool {
        neighbour(of: other, in: rows, step: 1)?.id == id || neighbour(of: other, in: rows, step: -1)?.id == id
    }

    /// The row on screen: the one holding the open lift. Before one is
    /// opened, as a workout starts, the one with the next set, so the strip's
    /// ring and the page agree from the first frame; once every set is done, the last.
    static func shown(open: WorkoutExercise.ID?, opening: WorkoutExercise.ID?, in rows: [ExerciseRow]) -> ExerciseRow? {
        let id = open ?? opening
        return rows.first { row in row.id == id || row.entries.contains { $0.exercise.id == id } } ?? rows.last
    }

    /// True when the same rows now stand in another order: a lift dragged
    /// in the strip, never one added or taken away. The pager has to find
    /// its page again then, as the page at its offset is another lift's.
    static func isReorder(from old: [ID], to new: [ID]) -> Bool {
        old != new && old.count == new.count && Set(old) == Set(new)
    }

    /// Where a dragged row goes as it passes over `target`: it takes the
    /// target's place, so dragged right it lands after the target and dragged
    /// left before it. `.some(nil)` is the end of the workout; nil means no move.
    static func dropPlace(of id: ID, onto target: ID, in rows: [ExerciseRow]) -> ExerciseRow?? {
        guard id != target, let from = rows.firstIndex(where: { $0.id == id }),
            let to = rows.firstIndex(where: { $0.id == target })
        else { return nil }
        if from > to { return .some(rows[to]) }
        return .some(rows.indices.contains(to + 1) ? rows[to + 1] : nil)
    }
}
