import DesignSystem
import Testing

@testable import Settings
@testable import Store

@Suite("A gym's own kit")
struct GymPiecesTests {
    @Test("a commercial gym has a cable, a rack over its bench and dumbbells")
    func commercial() {
        #expect(GymPieces.of(Gym.commercialKit) == [.cable, .rack(hasBench: true), .dumbbells])
    }

    @Test("a garage has only what is in it, and nothing at all is a mat")
    func home() {
        #expect(GymPieces.of(["bench", "dumbbell", "kettlebell"]) == [.kettlebells, .bench, .dumbbells])
        #expect(GymPieces.of(["squat_rack", "barbell"]) == [.rack(hasBench: false)])
        #expect(GymPieces.of(["band"]) == [.mat])
    }
}
