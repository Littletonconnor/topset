import Testing

@testable import Store

@Suite("Guessing a new exercise's choices from its name")
struct ExerciseBookGuessTests {
    @Test("a name close to a catalog exercise takes its movement, muscle and sidedness")
    func catalogMatch() throws {
        let guess = try #require(ExerciseBook.Draft.guess(for: "Single-arm cable lateral raise"))
        #expect(guess.movement == .raise)
        #expect(guess.muscle == "side_delts")
        #expect(guess.equipment == .cable)
        #expect(guess.unilateral)
    }

    @Test("an unknown word falls back to the last word that finds anything")
    func lastWord() throws {
        let guess = try #require(ExerciseBook.Draft.guess(for: "Zombie squat"))
        #expect(guess.movement == .squat)
        #expect(guess.muscle == "quads")
    }

    @Test("equipment in the name wins over the match's")
    func namedEquipment() throws {
        let guess = try #require(ExerciseBook.Draft.guess(for: "Band hamstring curl"))
        #expect(guess.equipment == .band)
        #expect(guess.movement == .legCurl)
    }

    @Test("a name with nothing to go on keeps the form as it is")
    func nothing() {
        #expect(ExerciseBook.Draft.guess(for: "Qx") == nil)
    }
}
