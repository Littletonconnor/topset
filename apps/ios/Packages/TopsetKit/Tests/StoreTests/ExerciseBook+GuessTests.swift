import Foundation
import Testing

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
        let slowest = try #require(times.max())
        #expect(slowest < .milliseconds(limit), "new_exercise_guess took \(slowest), budget \(limit) ms")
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
