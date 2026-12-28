import Foundation

/// One gym as PUT and GET /v1/gyms carry it: `GymSpec` in
/// packages/schema/src/athlete.ts. Equipment travels as the schema's strings.
public struct GymRecord: Codable, Hashable, Sendable, Identifiable {
    public struct Dumbbells: Codable, Hashable, Sendable {
        public var minLb: Double
        public var maxLb: Double
        public var stepLb: Double

        public init(minLb: Double, maxLb: Double, stepLb: Double) {
            self.minLb = minLb
            self.maxLb = maxLb
            self.stepLb = stepLb
        }

        enum CodingKeys: String, CodingKey {
            case minLb = "min_lb"
            case maxLb = "max_lb"
            case stepLb = "step_lb"
        }
    }

    public var id: GymID
    public var name: String
    public var isDefault: Bool
    public var barLb: Double
    public var platesLb: [Double]
    public var dumbbells: Dumbbells
    public var machineStepLb: Double
    public var equipment: [String]
    /// Equipment in the lifter's own words. Nil from a server before it was kept.
    public var ownEquipment: [String]?
    /// Exercises the lifter took out, by id. Nil from a server before they were kept.
    public var removedExercises: [String]?

    public init(
        id: GymID, name: String, isDefault: Bool, barLb: Double, platesLb: [Double], dumbbells: Dumbbells,
        machineStepLb: Double, equipment: [String], ownEquipment: [String]? = nil,
        removedExercises: [String]? = nil
    ) {
        self.id = id
        self.name = name
        self.isDefault = isDefault
        self.barLb = barLb
        self.platesLb = platesLb
        self.dumbbells = dumbbells
        self.machineStepLb = machineStepLb
        self.equipment = equipment
        self.ownEquipment = ownEquipment
        self.removedExercises = removedExercises
    }

    enum CodingKeys: String, CodingKey {
        case id, name, dumbbells, equipment
        case isDefault = "is_default"
        case barLb = "bar_lb"
        case platesLb = "plates_lb"
        case machineStepLb = "machine_step_lb"
        case ownEquipment = "own_equipment"
        case removedExercises = "removed_exercises"
    }
}

/// GET /v1/gyms.
public struct GymList: Decodable, Sendable {
    public var gyms: [GymRecord]
}
