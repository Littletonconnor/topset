import Testing

@testable import Training

@Suite("Workout figures")
struct WorkoutFiguresTests {
    let bench = ExerciseTraits(tracking: .weightReps, loadingType: .barbell, laterality: .bilateral)

    @Test("tonnage and working sets leave warm-ups out")
    func figures() {
        let sets = [
            SetInput(type: .warmup, loadLb: 135, reps: 5, rpe: nil),
            SetInput(type: .working, loadLb: 185, reps: 8, rpe: 8),
            SetInput(type: .working, loadLb: 185, reps: 7, rpe: 9),
        ]
        let figures = WorkoutFigures.make(durationSeconds: 3492, exercises: [.init(traits: bench, sets: sets)])
        #expect(figures.tonnageLb == 2775)
        #expect(figures.workingSets == 2)
    }

    @Test("durations read 58:12 and 1:04:09")
    func duration() {
        #expect(FigureText.duration(3492) == "58:12")
        #expect(FigureText.duration(3849) == "1:04:09")
        #expect(FigureText.duration(102) == "1:42")
    }
}
