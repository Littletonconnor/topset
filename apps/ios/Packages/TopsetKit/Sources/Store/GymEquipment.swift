import Foundation

/// The equipment onboarding and Settings ask about, spelled as the schema's
/// `Equipment` vocabulary. Bodyweight needs nothing, so it is not here.
public enum GymEquipment: String, CaseIterable, Codable, Sendable {
    case barbell
    case squatRack = "squat_rack"
    case bench
    case dumbbell
    case cable
    case machine
    case pullupBar = "pullup_bar"
    case smithMachine = "smith_machine"
    case kettlebell
    case band

    public var title: String {
        switch self {
        case .barbell: "Barbell"
        case .squatRack: "Squat rack"
        case .bench: "Bench"
        case .dumbbell: "Dumbbells"
        case .cable: "Cables"
        case .machine: "Machines"
        case .pullupBar: "Pull-up bar"
        case .smithMachine: "Smith machine"
        case .kettlebell: "Kettlebells"
        case .band: "Bands"
        }
    }
}

/// The six switches a gym shows, each standing for the equipment it covers:
/// "Barbell and rack" is the bar and the squat rack, "Machines" includes the
/// Smith machine. Kettlebells and bands have no switch and keep whatever
/// they were.
public enum GymKit: String, CaseIterable, Sendable {
    case barbellAndRack
    case dumbbells
    case cableStack
    case machines
    case pullupBar
    case bench

    public var title: String {
        switch self {
        case .barbellAndRack: String(localized: "Barbell and rack")
        case .dumbbells: String(localized: "Dumbbells")
        case .cableStack: String(localized: "Cable stack")
        case .machines: String(localized: "Machines")
        case .pullupBar: String(localized: "Pull-up bar")
        case .bench: String(localized: "Bench")
        }
    }

    /// The equipment this switch turns on or off together.
    public var equipment: Set<GymEquipment> {
        switch self {
        case .barbellAndRack: [.barbell, .squatRack]
        case .dumbbells: [.dumbbell]
        case .cableStack: [.cable]
        case .machines: [.machine, .smithMachine]
        case .pullupBar: [.pullupBar]
        case .bench: [.bench]
        }
    }

    /// On when the gym has any of this switch's equipment.
    public func isOn(in equipment: Set<GymEquipment>) -> Bool {
        !self.equipment.isDisjoint(with: equipment)
    }

    /// The gym's equipment with this switch's items added or removed.
    public func set(_ on: Bool, in equipment: Set<GymEquipment>) -> Set<GymEquipment> {
        on ? equipment.union(self.equipment) : equipment.subtracting(self.equipment)
    }
}
