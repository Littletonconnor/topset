import Store
import SwiftUI
import Training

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

    static var bars: [Double] { WeightUnit.current.bars }
    static var plates: [Double] { WeightUnit.current.plates }

    var place: Place
    var equipment: Set<GymEquipment>
    var barLb: Double
    var plates: [Double]
    var dumbbellMaxLb: Double

    init(gym: Gym?) {
        place = gym?.name == GymType.home.title ? .home : .commercial
        equipment = gym?.equipment ?? Set(GymEquipment.allCases)
        let standard = WeightUnit.current.standardGym
        barLb = gym?.barLb ?? standard.barLb
        plates = Self.plates.filter { (gym?.platesLb ?? standard.platesLb).contains($0) }
        dumbbellMaxLb = gym?.dumbbellMaxLb ?? standard.dumbbells.maxLb
    }

    /// Picking Home starts from a home gym's usual kit; Commercial from everything.
    mutating func apply(_ place: Place) {
        let standard = WeightUnit.current.standardGym
        switch place {
        case .home:
            equipment = [.barbell, .squatRack, .bench, .dumbbell, .pullupBar]
            dumbbellMaxLb = min(dumbbellMaxLb, standard.dumbbells.maxLb / 2)
        case .commercial, .both:
            equipment = Set(GymEquipment.allCases)
            dumbbellMaxLb = max(dumbbellMaxLb, standard.dumbbells.maxLb)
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
