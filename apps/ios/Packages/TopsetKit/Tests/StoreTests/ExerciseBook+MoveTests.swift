import Store
import Testing
import Training

@Suite("Exercise book: a move from its name")
struct ExerciseBookMoveTests {
    @Test("a name that says nothing is a bodyweight move counted in reps")
    func plain() {
        let draft = ExerciseBook.moveDraft("Zorbles")
        #expect(draft.equipment == .bodyweight && draft.tracking == .reps)
        let exercise = ExerciseBook.unsaved(draft)
        #expect(exercise.name == "Zorbles" && exercise.id.isEmpty)
    }

    @Test("a name that says a dumbbell can take a weight, and nothing is counted by distance")
    func guessed() {
        #expect(ExerciseBook.moveDraft("DB zorble squat").equipment == .dumbbell)
        for name in ["Hill sprint repeats", "Sandbag carry shuffle"] {
            let tracking = ExerciseBook.moveDraft(name).tracking
            #expect(tracking != .distanceTime && tracking != .weightDistance, "\(name)")
        }
    }
}
