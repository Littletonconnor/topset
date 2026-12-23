import DesignSystem
import Store
import Testing

@testable import Onboarding

@MainActor
@Suite("Your gym")
struct YourGymFormTests {
    @Test("with no gym yet it starts as a commercial gym with every plate but 1.25")
    func defaults() {
        let form = YourGymForm(gym: nil)
        #expect(form.place == .commercial)
        #expect(form.equipment.count == GymEquipment.allCases.count)
        #expect(form.plates == [45, 35, 25, 10, 5, 2.5])
        #expect(form.barLb == 45)
    }

    @Test("picking Home trims the kit and the rack; Commercial restores them")
    func home() {
        var form = YourGymForm(gym: nil)
        form.apply(.home)
        #expect(!form.equipment.contains(.cable))
        #expect(form.dumbbellMaxLb == 50)
        form.apply(.commercial)
        #expect(form.equipment.contains(.cable))
        #expect(form.dumbbellMaxLb == 100)
    }

    @Test("saving writes the plates largest first")
    func write() {
        var form = YourGymForm(gym: nil)
        form.plates = [2.5, 45, 10]
        let gym = Gym(name: "Gym", kind: .commercial, isDefault: true)
        form.write(to: gym)
        #expect(gym.platesLb == [45, 10, 2.5])
    }

    @Test("every switch has its picture, and a tap turns it off and on")
    func kits() {
        #expect(GymKit.allCases.allSatisfy { GearPicture(rawValue: $0.rawValue) != nil })
        var form = YourGymForm(gym: nil)
        form.toggle(.machines)
        #expect(!form.equipment.contains(.machine) && !form.equipment.contains(.smithMachine))
        form.toggle(.machines)
        #expect(form.equipment.contains(.machine))
    }
}
