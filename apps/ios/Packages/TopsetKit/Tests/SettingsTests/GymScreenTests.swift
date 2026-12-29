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

    @Test("a muscle's row says all until one is out")
    func count() {
        #expect(GymScreen.count(153, of: 153) == "All 153")
        #expect(GymScreen.count(145, of: 153) == "145 of 153")
    }

    @Test("the dumbbells row gives the range in the lifter's unit")
    func dumbbells() {
        #expect(GymScreen.dumbbellsSummary(Gym(name: "My gym", kind: .commercial, isDefault: true)) == "5–100 lb")
    }

    @Test("Remove all takes every lift out, and the same button adds them back")
    func removeAll() {
        let chest = MuscleFilter.chest.catalog
        let none = GymLiftsSection.changed(GymLifts(), all: chest, adding: false)
        #expect(none.list(.chest).isEmpty)
        #expect(GymLiftsSection.changed(none, all: chest, adding: true).list(.chest) == chest)
    }

    @Test("a small gym is named by what stands in it, a full one by how much it has")
    func equipmentLine() {
        let gym = Gym(name: "Garage", kind: .home, isDefault: true)
        gym.kit = ["bench", "dumbbell", "kettlebell"]
        #expect(GymScreen.equipmentLine(gym) == "Kettlebells, bench, and dumbbells")
        gym.kit = ["band"]
        #expect(GymScreen.equipmentLine(gym).hasSuffix("of \(EquipmentList.count) kinds of equipment"))
        #expect(GymScreen.exercises(1) == "1 exercise")
    }
}
