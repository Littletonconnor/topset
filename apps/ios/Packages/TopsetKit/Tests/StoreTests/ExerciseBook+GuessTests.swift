import Foundation
import Testing
import Training

@testable import Store

@Suite("Guessing a new exercise's choices from its name")
struct ExerciseBookGuessTests {
    @Test("a name close to a catalog exercise takes its movement, muscle and sidedness")
    func catalogMatch() throws {
        let guess = try #require(ExerciseBook.guess(for: "Single-arm cable lateral raise"))
        #expect(guess.movement == .raise)
        #expect(guess.muscle == "side_delts")
        #expect(guess.equipment == .cable)
        #expect(guess.unilateral)
    }

    @Test("an unknown word falls back to the last word that finds anything")
    func lastWord() throws {
        let guess = try #require(ExerciseBook.guess(for: "Zombie squat"))
        #expect(guess.movement == .squat)
        #expect(guess.muscle == "quads")
    }

    @Test("equipment in the name wins over the match's")
    func namedEquipment() throws {
        let guess = try #require(ExerciseBook.guess(for: "Band hamstring curl"))
        #expect(guess.equipment == .band)
        #expect(guess.movement == .legCurl)
    }

    @Test("a hold, a carry or cardio logs like the catalog exercise it matches")
    func loggedLikeTheMatch() throws {
        #expect(try #require(ExerciseBook.guess(for: "Banded plank")).tracking == .time)
        #expect(try #require(ExerciseBook.guess(for: "Kettlebell farmer's carry")).tracking == .weightDistance)
        #expect(try #require(ExerciseBook.guess(for: "Cable lateral raise")).tracking == .weightReps)
    }

    @Test("new equipment brings its way of logging, unless the lifter picked a hold, carry or cardio")
    func trackingFollowsEquipment() {
        #expect(ExerciseBook.usualTracking(of: "bodyweight", current: "weight_reps") == "reps")
        #expect(ExerciseBook.usualTracking(of: "barbell", current: "reps") == "weight_reps")
        #expect(ExerciseBook.usualTracking(of: "barbell", current: "time") == "time")
    }

    @Test("a hold or cardio has no weight step, and an assisted lift steps its help like a machine")
    func loadingByTracking() {
        func draft(_ tracking: Tracking) -> ExerciseBook.Draft {
            ExerciseBook.Draft(
                name: "X", movement: .squat, muscle: "quads", equipment: .bodyweight, unilateral: false,
                tracking: tracking)
        }
        #expect(draft(.time).loadingType == .time)
        #expect(draft(.distanceTime).loadingType == .time)
        #expect(draft(.assistedReps).loadingType == .machine)
        #expect(draft(.weightDistance).loadingType == .bodyweight)
    }

    @Test("a custom carry reads in yards or metres and custom cardio in miles or kilometres, as the server says")
    func customDistanceUnit() {
        #expect(CustomExercise.distanceUnit("weight_distance") == .short)
        #expect(CustomExercise.distanceUnit("distance_time") == .long)
        #expect(CustomExercise.distanceUnit("time") == nil)
    }

    @Test("a name with nothing to go on keeps the form as it is")
    func nothing() {
        #expect(ExerciseBook.guess(for: "Qx") == nil)
    }

    @Test("guessing keeps up with typing: every keystroke inside one tap's budget")
    func guessBudget() throws {
        let limit = try Self.budget("new_exercise_guess")
        _ = ExerciseBook.guess(for: "warm")
        let typed = "single arm cable hip flexion"
        let clock = ContinuousClock()
        // Each keystroke's fastest of five typings, then the slowest keystroke: the shared runner pausing the
        // test or running other tests beside it only adds to a typing, and a slow keystroke is slow every time.
        let times = try (1...typed.count).map { length in
            let prefix = String(typed.prefix(length))
            return try #require((0..<5).map { _ in clock.measure { _ = ExerciseBook.guess(for: prefix) } }.min())
        }
        let fastestEach = try #require(times.max())
        #expect(fastestEach < .milliseconds(limit), "new_exercise_guess took \(fastestEach), budget \(limit) ms")
    }

    /// A budget's limit in milliseconds from perf-budgets.json at the repo root.
    private static func budget(_ id: String, file: String = #filePath) throws -> Int {
        var root = URL(filePath: file)
        // Tests/StoreTests/ExerciseBook+GuessTests.swift is seven levels below the root.
        for _ in 0..<7 { root.deleteLastPathComponent() }
        let data = try Data(contentsOf: root.appending(path: "perf-budgets.json"))
        let object = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        let budgets = object?["budgets"] as? [[String: Any]] ?? []
        let limit = budgets.first { $0["id"] as? String == id }?["limit"] as? Int
        return try #require(limit)
    }
}
