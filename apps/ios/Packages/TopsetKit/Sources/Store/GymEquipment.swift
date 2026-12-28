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
