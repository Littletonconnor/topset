import Testing
import Training

@testable import Store

@Suite("Exercise match")
struct ExerciseMatchTests {
    static func exercise(_ id: String, _ name: String, aliases: [String] = [], equipment: [String] = ["barbell"])
        -> CatalogExercise
    {
        CatalogExercise(
            id: id, name: name, aliases: aliases, equipment: equipment, loadingType: .barbell, mechanic: .compound,
            laterality: .bilateral, tracking: .weightReps)
    }

    static let match = ExerciseMatch([
        exercise("barbell-bench-press", "Barbell Bench Press", aliases: ["bench press"]),
        exercise("dumbbell-bench-press", "Dumbbell Bench Press", equipment: ["dumbbell"]),
        exercise("overhead-press", "Overhead Press"),
        exercise("pull-up", "Pull-Up", aliases: ["pullup"], equipment: ["pull_up_bar"]),
        exercise(
            "dumbbell-lateral-raise", "Dumbbell Lateral Raise", aliases: ["lateral raise"], equipment: ["dumbbell"]),
    ])

    @Test(
        "Strong and Hevy names find the catalog exercise",
        arguments: [
            ("Bench Press (Barbell)", "barbell-bench-press"),
            ("Bench Press (Dumbbell)", "dumbbell-bench-press"),
            ("Overhead Press (Barbell)", "overhead-press"),
            ("Pull Up", "pull-up"),
            ("Pull Up (Assisted)", "pull-up"),
            ("barbell bench press", "barbell-bench-press"),
        ])
    func found(name: String, id: String) {
        #expect(Self.match.exercise(named: name)?.id == id)
    }

    @Test("a plain name with other equipment is not a match")
    func otherEquipment() {
        #expect(Self.match.exercise(named: "Lateral Raise (Cable)") == nil)
        #expect(Self.match.exercise(named: "Zercher Carry") == nil)
    }

    @Test("names split into the movement and the equipment in brackets")
    func split() {
        #expect(ExerciseMatch.split("Bench Press (Barbell)") == ("bench press", "barbell"))
        #expect(ExerciseMatch.split("Pull-Up") == ("pull up", nil))
    }
}
