import Testing

@testable import Store

@Suite("Gym equipment switches")
struct GymEquipmentTests {
    @Test("a switch turns its equipment on and off together and leaves the rest")
    func kit() {
        var equipment: Set<GymEquipment> = [.kettlebell, .barbell]
        #expect(GymKit.barbellAndRack.isOn(in: equipment))
        equipment = GymKit.barbellAndRack.set(false, in: equipment)
        #expect(equipment == [.kettlebell])
        equipment = GymKit.machines.set(true, in: equipment)
        #expect(equipment == [.kettlebell, .machine, .smithMachine])
    }

    @Test("a gym with cables or machines reads as commercial, else home")
    func kind() {
        let gym = Gym(name: "Garage", kind: .home, isDefault: false)
        #expect(gym.kind == .home)
        gym.equipment.insert(.cable)
        #expect(gym.kind == .commercial)
    }
}
