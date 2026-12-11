import Contracts
import Foundation
import SwiftData
import Training

/// Somewhere the lifter trains, and what it can load. Suggested weights snap
/// to the default gym, and the plate hint uses its bar and plates. Mirrors
/// `Gym` in packages/schema/src/athlete.ts.
@Model
public final class Gym {
    /// "gym_" and a ULID.
    @Attribute(.unique) public var id: String
    public var athlete: Athlete?
    public var name: String
    /// Exactly one per athlete.
    public var isDefault: Bool
    public var barLb: Double
    /// Plate sizes owned in pairs, largest first.
    public var platesLb: [Double]
    public var dumbbellMinLb: Double
    public var dumbbellMaxLb: Double
    public var dumbbellStepLb: Double
    /// Smallest stack jump; also used for cables.
    public var machineStepLb: Double
    /// Equipment ids from the schema's vocabulary: "barbell", "squat_rack".
    var equipmentRaw: [String]
    public var createdAt: Date

    public init(name: String, kind: GymType, isDefault: Bool, at date: Date = .now) {
        id = GymID().rawValue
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

    var equipment: [GymEquipment] {
        switch self {
        case .commercial: GymEquipment.allCases
        case .home: [.barbell, .squatRack, .bench, .dumbbell, .pullupBar]
        }
    }
}
