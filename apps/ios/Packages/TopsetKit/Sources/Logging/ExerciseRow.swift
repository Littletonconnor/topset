import CoreGraphics
import Store
import Training

/// One lift or superset in the strip, with its place: a lift on its own, or a superset's
/// lifts. Keyed by its first lift, so moving it keeps its card.
struct ExerciseRow: Identifiable {
    let id: WorkoutExercise.ID
    let index: Int
    let entries: [WorkoutProgress.Entry]

    /// The sets the strip ticks under the drawing: working sets only, never a warm-up.
    var workingSets: [WorkoutSet] { entries.flatMap(\.sets).filter { $0.type != .warmup } }

    /// Every working set logged: the strip's check, matching its ticks. An
    /// unlogged warm-up doesn't hold it back.
    var isDone: Bool {
        let sets = workingSets
        return !sets.isEmpty && sets.allSatisfy(\.isLogged)
    }

    static func rows(_ blocks: [[WorkoutProgress.Entry]]) -> [ExerciseRow] {
        blocks.indices.compactMap { index in
            blocks[index].first.map { ExerciseRow(id: $0.exercise.id, index: index, entries: blocks[index]) }
        }
    }

    /// The row `step` places from `id`'s (1 the next, -1 the one before), or nil past either end.
    static func neighbour(of id: ID?, in rows: [ExerciseRow], step: Int) -> ExerciseRow? {
        guard let index = rows.firstIndex(where: { $0.id == id }), rows.indices.contains(index + step) else {
            return nil
        }
        return rows[index + step]
    }

    /// A sideways swipe on the page: 1 for the next lift (finger to the left),
    /// -1 for the one before, nil for a scroll or a short drag.
    static func swipeStep(_ translation: CGSize) -> Int? {
        guard abs(translation.width) >= 60, abs(translation.width) > abs(translation.height) * 1.5 else {
            return nil
        }
        return translation.width < 0 ? 1 : -1
    }
}
