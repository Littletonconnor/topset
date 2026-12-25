import Testing
import Training

@testable import Store

@Suite("Words and lifts for something that hurts")
struct SoreTextTests {
    @Test("every easier lift is in the catalog and works the muscle it is listed under")
    func catalog() throws {
        for spot in SoreSpot.allCases {
            for muscle in Muscle.allCases {
                for lift in EasierLift.lifts(for: spot, muscle) {
                    let exercise = try #require(Catalog.exercise(lift.id))
                    #expect(exercise.primaryMuscles.first == muscle.rawValue)
                }
            }
        }
    }

    @Test("the muscle is named the way a lifter says it")
    func names() throws {
        #expect(SoreText.title(.muscle, muscle: "Chest") == "Chest")
        let incline = try #require(Catalog.exercise("incline-barbell-bench-press"))
        #expect(SoreText.muscle(incline) == "Chest")
        let squat = try #require(Catalog.exercise("back-squat"))
        #expect(SoreText.muscle(squat) == "Quads")
    }
}
