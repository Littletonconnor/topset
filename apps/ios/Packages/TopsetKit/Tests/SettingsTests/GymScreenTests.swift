import Store
import Testing

@testable import Settings

@MainActor
@Suite("Gym screen")
struct GymScreenTests {
    @Test("the equipment row counts what the gym has, and what the lifter added")
    func summary() {
        let gym = Gym(name: "Garage", kind: .home, isDefault: true)
        gym.kit = ["barbell", "bench"]
        #expect(GymScreen.equipmentSummary(gym) == "2 of \(EquipmentList.count)")
        gym.addOwnEquipment("Tractor pull rig")
        #expect(GymScreen.equipmentSummary(gym) == "2 of \(EquipmentList.count) + 1 of your own")
    }

    @Test("a gym's row says all equipment until something is turned off")
    func row() {
        let gym = Gym(name: "Garage", kind: .commercial, isDefault: true)
        #expect(GymScreen.summary(gym) == "All equipment")
        gym.kit = ["barbell", "bench"]
        #expect(GymScreen.summary(gym) == "2 of \(EquipmentList.count) pieces")
    }
}
