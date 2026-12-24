import Testing

@testable import Training

@Suite("What counts as cardio")
struct CardioExercisesTests {
    @Test("each family holds the same exercises as the server's list")
    func fixture() throws {
        let families: [String: [String]] = try rawFixture("cardio")["families"].decode()
        #expect(families.count == CardioFamily.allCases.count)
        for family in CardioFamily.allCases {
            #expect(families[family.rawValue] == CardioExercises.ids(of: family))
        }
    }

    @Test("lifts, holds and carries are not cardio, and only runs and walks are on foot")
    func lifts() {
        for id in ["back-squat", "plank", "farmer-s-carry"] { #expect(!CardioExercises.isCardio(id)) }
        #expect(CardioExercises.isCardio("spin-bike") && !CardioExercises.isOnFoot("spin-bike"))
        #expect(CardioExercises.isOnFoot("hike") && CardioExercises.isOnFoot("treadmill-run"))
        #expect(Set(CardioExercises.ids).count == CardioExercises.ids.count)
    }
}
