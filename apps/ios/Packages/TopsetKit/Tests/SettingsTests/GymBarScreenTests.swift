import Store
import Testing

@testable import Settings

@MainActor
@Suite("My gym's bar and plates")
struct GymBarScreenTests {
    @Test("the smallest jump is the lightest plate on both sides")
    func jump() {
        #expect(GymBarScreen.jump([45, 25, 2.5]) == "Your smallest jump is 5 lb, 2.5 lb a side")
        #expect(GymBarScreen.jump([]) == nil)
        #expect(GymBarScreen.bar(45) == "45 lb bar")
    }

    @Test("a gym with no barbell says so")
    func barSummary() {
        let gym = Gym(name: "Garage", kind: .home, isDefault: true)
        gym.kit = ["barbell", "bench"]
        #expect(GymBarScreen.barSummary(gym) == "45 lb bar")
        gym.kit = ["bench", "dumbbell"]
        #expect(GymBarScreen.barSummary(gym) == "No bar")
    }

    @Test("ticking a plate keeps them heaviest first, and any size the list doesn't show")
    func toggled() {
        #expect(GymBarScreen.toggled(10, in: [45, 2.5, 1]) == [45, 10, 2.5, 1])
        #expect(GymBarScreen.toggled(45, in: [45, 10, 1]) == [10, 1])
    }
}
