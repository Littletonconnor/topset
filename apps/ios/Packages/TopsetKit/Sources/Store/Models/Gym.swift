import Contracts
import Foundation
import SwiftData
import Training

/// The typed side of the generated `Gym`: what the screens and plate math read.
extension Gym {
    /// A new gym of one kind, with that kind's usual equipment.
    public convenience init(name: String, kind: GymType, isDefault: Bool, at date: Date = .now) {
        self.init(id: GymID().rawValue)
        self.name = name
        self.isDefault = isDefault
        barLb = 45
        platesLb = GymInput.standard.platesLb
        dumbbellMinLb = 5
        dumbbellMaxLb = kind == .home ? 50 : 100
        dumbbellStepLb = 5
        machineStepLb = 5
        equipmentRaw = kind.equipment.map(\.rawValue)
        createdAt = date
    }

    public var equipment: Set<GymEquipment> {
        get { Set(equipmentRaw.compactMap(GymEquipment.init(rawValue:))) }
        set { equipmentRaw = newValue.map(\.rawValue).sorted() }
    }

    /// Commercial when it has cables or machines, else Home: what the gym's
    /// row in Units and equipment says.
    public var kind: GymType {
        equipment.isDisjoint(with: [.cable, .machine]) ? .home : .commercial
    }

    /// What the load math needs.
    public var input: GymInput {
        GymInput(
            barLb: barLb,
            platesLb: platesLb,
            dumbbells: .init(minLb: dumbbellMinLb, maxLb: max(dumbbellMinLb, dumbbellMaxLb), stepLb: dumbbellStepLb),
            machineStepLb: machineStepLb
        )
    }
}

/// The kind of gym, which sets its starting equipment.
public enum GymType: String, CaseIterable, Sendable {
    case commercial
    case home

    public var title: String {
        switch self {
        case .commercial: "Commercial gym"
        case .home: "Home gym"
        }
    }

    /// "Commercial", "Home".
    public var shortTitle: String {
        switch self {
        case .commercial: String(localized: "Commercial")
        case .home: String(localized: "Home")
        }
    }

    var equipment: [GymEquipment] {
        switch self {
        case .commercial: GymEquipment.allCases
        case .home: [.barbell, .squatRack, .bench, .dumbbell, .pullupBar]
        }
    }
}
