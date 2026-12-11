import Testing

@testable import Store

@Suite("Guessing a movement from a name")
struct ExerciseMovementGuessTests {
    @Test(
        "key words pick the movement, specific ones first",
        arguments: [
            ("seated leg curl", ExerciseMovement.legCurl),
            ("preacher curl", .curl),
            ("bulgarian split squat", .lunge),
            ("incline press", .inclinePress),
            ("chest supported row", .row),
            ("zercher carry", .core),
        ])
    func guess(name: String, movement: ExerciseMovement) {
        #expect(ExerciseMovement.guess(from: name) == movement)
    }
}
