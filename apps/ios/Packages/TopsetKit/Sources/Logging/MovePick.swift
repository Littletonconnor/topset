import DesignSystem
import Store
import SwiftData

/// A move on its way into a HIIT workout: one from the catalog or of the lifter's own, one they typed that
/// doesn't exist yet, or one in the workout already.
struct MovePick: Hashable {
    /// Its exercise is made only when the move is added, so looking at one leaves nothing behind.
    var move: HIITMove
    /// The name as typed, for a move that is new.
    var newName: String?
    /// It is in the workout already, and the wheels change it.
    var isEdit = false

    init(_ move: HIITMove, isEdit: Bool = false) {
        // Squats picked twice are two moves, never a change to the first.
        self.move = isEdit ? move : move.another
        self.isEdit = isEdit
    }

    init(newName: String) {
        let exercise = ExerciseBook.unsaved(ExerciseBook.moveDraft(newName))
        move = HIITMove(exerciseID: "", name: exercise.name)
        self.newName = newName
    }

    var exercise: CatalogExercise? {
        newName.map { ExerciseBook.unsaved(ExerciseBook.moveDraft($0)) } ?? Catalog.exercise(move.exerciseID)
    }

    /// Who stands in its picture.
    var drawing: String { Self.drawing(of: exercise, id: move.exerciseID) }

    static func drawing(of exercise: CatalogExercise?, id: String) -> String {
        id.isEmpty ? ExerciseMovement.drawing(forIcon: exercise?.icon) : id
    }

    /// The move ready to add, its exercise made now if it is a new one.
    @MainActor
    func ready(_ move: HIITMove, in context: ModelContext) -> HIITMove {
        guard let newName else { return move }
        let exercise = ExerciseBook(context: context).create(ExerciseBook.moveDraft(newName))
        ExerciseIcon.register(drawing: ExerciseMovement.drawing(forIcon: exercise.icon), for: exercise.id)
        var ready = move
        ready.exerciseID = exercise.id
        return ready
    }
}
