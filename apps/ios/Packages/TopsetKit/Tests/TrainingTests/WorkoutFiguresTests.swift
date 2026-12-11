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

    @Test("changes are facts, never praise")
    func change() {
        #expect(WorkoutFigures.change(21_600, from: 20_377) == "+6% vs last")
        #expect(WorkoutFigures.change(19_000, from: 20_000) == "−5% vs last")
        #expect(WorkoutFigures.change(100, from: nil) == nil)
    }

    @Test("durations read 58:12 and 1:04:09")
    func duration() {
        #expect(FigureText.duration(3492) == "58:12")
        #expect(FigureText.duration(3849) == "1:04:09")
        #expect(FigureText.duration(102) == "1:42")
    }

    @Test("tonnage shortens past ten thousand")
    func tonnage() {
        #expect(FigureText.tonnage(9450) == "9,450")
        #expect(FigureText.tonnage(21_640) == "21.6k")
        #expect(FigureText.tonnage(1005) == "1,005")
        #expect(FigureText.tonnage(340_980) == "341k")
    }
}
