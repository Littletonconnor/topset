import Store
import SwiftUI

/// The gym step's answers before they save.
struct YourGymForm: Equatable {
    enum Place: CaseIterable {
        case commercial
        case home
        case both

        var title: LocalizedStringKey {
            switch self {
            case .commercial: "Commercial"
            case .home: "Home"
            case .both: "Both"
            }
        }
    }

    static let bars: [Double] = [45, 35, 33, 25, 15]
    static let plates: [Double] = [45, 35, 25, 10, 5, 2.5]

    var place: Place
    var equipment: Set<GymEquipment>
    var barLb: Double
    var plates: [Double]
    var dumbbellMaxLb: Double

    init(gym: Gym?) {
        place = gym?.name == GymType.home.title ? .home : .commercial
        equipment = gym?.equipment ?? Set(GymEquipment.allCases)
        barLb = gym?.barLb ?? 45
        plates = Self.plates.filter { (gym?.platesLb ?? [45, 35, 25, 10, 5, 2.5]).contains($0) }
        dumbbellMaxLb = gym?.dumbbellMaxLb ?? 100
    }

    /// Picking Home starts from a home gym's usual kit; Commercial from everything.
    mutating func apply(_ place: Place) {
        switch place {
        case .home:
            equipment = [.barbell, .squatRack, .bench, .dumbbell, .pullupBar]
            dumbbellMaxLb = min(dumbbellMaxLb, 50)
        case .commercial, .both:
            equipment = Set(GymEquipment.allCases)
            dumbbellMaxLb = max(dumbbellMaxLb, 100)
        }
    }

    func binding(for kit: GymKit, in form: Binding<YourGymForm>) -> Binding<Bool> {
        Binding(
            get: { kit.isOn(in: form.wrappedValue.equipment) },
            set: { on in form.wrappedValue.equipment = kit.set(on, in: form.wrappedValue.equipment) }
        )
    }

    func write(to gym: Gym) {
        gym.equipment = equipment
        gym.barLb = barLb
        gym.platesLb = plates.sorted(by: >)
        gym.dumbbellMaxLb = dumbbellMaxLb
    }
}
