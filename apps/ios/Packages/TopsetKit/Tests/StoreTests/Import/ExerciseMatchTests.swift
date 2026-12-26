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

    @Test("a changed list of exercises is matched afresh")
    func changedList() {
        let press = Self.exercise("landmine-press", "Landmine Press")
        let own = Self.exercise("cx_1", "Zercher Carry")
        #expect(ExerciseMatch.of([press]).exercise(named: "Zercher Carry") == nil)
        #expect(ExerciseMatch.of([press, own]).exercise(named: "Zercher Carry")?.id == "cx_1")
        #expect(ExerciseMatch.of([press]).exercise(named: "Zercher Carry") == nil)
    }

    @Test("names split into the movement and the equipment in brackets")
    func split() {
        #expect(ExerciseMatch.split("Bench Press (Barbell)") == ("bench press", "barbell"))
        #expect(ExerciseMatch.split("Pull-Up") == ("pull up", nil))
    }

    @Test("an exact name is Sure, a near name is Possible with its guess, nothing close is None")
    func bands() {
        #expect(Self.match.classify("Bench Press (Barbell)").band == .sure)
        let near = Self.match.classify("Dumbell Lateral Raises")
        #expect(near.band != .none)
        #expect(near.exercise?.id == "dumbbell-lateral-raise")
        #expect(Self.match.classify("Jefferson Curl").band == .none)
    }

    @Test("two candidates within 0.05 of each other are a toss-up for the lifter")
    func tie() {
        let curls = ExerciseMatch([
            Self.exercise("seated-leg-curl", "Seated Leg Curl", equipment: ["machine"]),
            Self.exercise("lying-leg-curl", "Lying Leg Curl", equipment: ["machine"]),
        ])
        #expect(curls.classify("Leg Curl").band == .possible)
    }

    static let arms = ExerciseMatch([
        exercise(
            "ez-bar-skull-crusher", "EZ-Bar Skull Crusher", aliases: ["skull crusher"], equipment: ["ez_bar", "bench"]),
        exercise("dumbbell-skull-crusher", "Dumbbell Skull Crusher", equipment: ["dumbbell", "bench"]),
        exercise(
            "overhead-cable-triceps-extension", "Overhead Cable Triceps Extension",
            aliases: ["overhead rope extension"], equipment: ["cable", "rope_attachment"]),
        exercise("overhead-dumbbell-triceps-extension", "Overhead Dumbbell Triceps Extension", equipment: ["dumbbell"]),
        exercise("lying-cable-triceps-extension", "Lying Cable Triceps Extension", equipment: ["cable", "bench"]),
    ])

    @Test(
        "another app's spelling with its equipment or attachment is a sure match",
        arguments: [
            ("Skullcrusher (EZ Bar)", "ez-bar-skull-crusher"),
            ("EZ bar skull crushers", "ez-bar-skull-crusher"),
            ("Skullcrusher (Dumbbell)", "dumbbell-skull-crusher"),
            ("Rope overhead extensions", "overhead-cable-triceps-extension"),
            ("Overhead Triceps Extension (Rope)", "overhead-cable-triceps-extension"),
        ])
    func otherApps(name: String, id: String) {
        let result = Self.arms.classify(name)
        #expect(result.band == .sure)
        #expect(result.exercise?.id == id)
    }

    @Test("a name that fits two variants equally is a guess for the lifter to confirm")
    func ambiguous() {
        let result = Self.arms.classify("Triceps Extension (Cable)")
        #expect(result.band == .possible)
        #expect(result.exercise?.id == "overhead-cable-triceps-extension")
        #expect(
            Self.arms.candidates(for: "Triceps Extension (Cable)").prefix(2).map(\.id) == [
                "overhead-cable-triceps-extension", "lying-cable-triceps-extension",
            ])
    }

    @Test("candidates come best first")
    func candidates() {
        #expect(Self.match.candidates(for: "DB Bench").first?.id == "dumbbell-bench-press")
    }
}
