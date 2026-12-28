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

    @Test("a new gym has every piece of equipment, until the lifter picks from the list")
    func kit() {
        let gym = Gym(name: "Gym", kind: .commercial, isDefault: true)
        #expect(EquipmentList.owned(in: gym.kit) == EquipmentList.count)
        gym.kit = ["cable", "leg_press_machine"]
        #expect(gym.kit == ["bodyweight", "cable", "leg_press_machine"])
        #expect(gym.equipment == [.cable])
    }

    @Test("a switch turned off on a new gym takes only what goes with it, and back on brings it all back")
    func switchOffAndOn() {
        let gym = Gym(name: "Gym", kind: .commercial, isDefault: true)
        let everything = gym.kit
        gym.equipment.remove(.pullupBar)
        #expect(!gym.kit.contains("pullup_bar"))
        #expect(gym.kit.isSuperset(of: ["yoke", "rope_attachment", "leg_press_machine", "treadmill"]))
        gym.equipment.insert(.pullupBar)
        #expect(gym.kit == everything)
        gym.equipment.subtract([.machine, .smithMachine])
        #expect(gym.kit.isDisjoint(with: ["machine", "leg_press_machine", "neck_machine"]))
        gym.equipment.formUnion([.machine, .smithMachine])
        #expect(gym.kit == everything)
    }

    @Test("setup's switches on a picked list change only what goes with them")
    func switches() {
        let gym = Gym(name: "Gym", kind: .commercial, isDefault: true)
        gym.kit = ["cable", "rope_attachment", "machine", "leg_press_machine", "yoke"]
        gym.equipment = [.machine]
        #expect(gym.kit == ["bodyweight", "machine", "leg_press_machine", "yoke"])
    }

    @Test("own equipment is trimmed and kept once")
    func ownEquipment() {
        let gym = Gym(name: "Home", kind: .home, isDefault: true)
        gym.addOwnEquipment("  Tractor pull rig ")
        gym.addOwnEquipment("tractor pull RIG")
        gym.addOwnEquipment("  ")
        #expect(gym.ownEquipment == ["Tractor pull rig"])
    }

    @Test("the dumbbell range never runs backwards or below a pound")
    func range() {
        let gym = Gym(name: "Home", kind: .home, isDefault: true)
        gym.dumbbellMinLb = 60
        #expect(gym.input.dumbbells.maxLb == 60)
        gym.dumbbellMinLb = -5
        gym.dumbbellMaxLb = 0
        #expect(gym.input.dumbbells.minLb == 1)
        #expect(gym.input.dumbbells.maxLb == 1)
    }
}
