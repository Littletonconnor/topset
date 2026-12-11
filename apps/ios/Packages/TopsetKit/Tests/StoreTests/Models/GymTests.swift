import Store
import Testing
import Training

@Suite("Gym")
struct GymTests {
    @Test("a commercial gym loads like the standard one")
    func commercial() {
        let gym = Gym(name: "Gym", kind: .commercial, isDefault: true)
        #expect(gym.input == .standard)
    }

    @Test("a home gym's rack stops at 50 lb and its kit is smaller")
    func home() {
        let gym = Gym(name: "Home", kind: .home, isDefault: true)
        #expect(gym.input.dumbbells.maxLb == 50)
        #expect(gym.equipment == [.barbell, .squatRack, .bench, .dumbbell, .pullupBar])
    }

    @Test("the dumbbell range never runs backwards")
    func range() {
        let gym = Gym(name: "Home", kind: .home, isDefault: true)
        gym.dumbbellMinLb = 60
        #expect(gym.input.dumbbells.maxLb == 60)
    }
}
