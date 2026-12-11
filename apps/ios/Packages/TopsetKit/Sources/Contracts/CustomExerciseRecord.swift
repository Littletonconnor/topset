import Foundation

/// An exercise the lifter made, with the catalog's fields so the math and the
/// drawings treat it like any catalog row: `CustomExerciseSpec` in
/// packages/schema/src/exercise.ts. Vocabulary values travel as the schema's
/// strings ("weight_reps", "barbell").
public struct CustomExerciseRecord: Codable, Hashable, Sendable, Identifiable {
    public var id: CustomExerciseID
    public var name: String
    public var aliases: [String]
    public var movementPattern: String
    public var primaryMuscles: [String]
    public var secondaryMuscles: [String]
    public var equipment: [String]
    public var loadingType: String
    public var mechanic: String
    public var laterality: String
    public var tracking: String
    public var icon: String
    public var equipmentBadge: String

    public init(
        id: CustomExerciseID,
        name: String,
        aliases: [String] = [],
        movementPattern: String,
        primaryMuscles: [String],
        secondaryMuscles: [String] = [],
        equipment: [String],
        loadingType: String,
        mechanic: String,
        laterality: String,
        tracking: String,
        icon: String,
        equipmentBadge: String
    ) {
        self.id = id
        self.name = name
        self.aliases = aliases
        self.movementPattern = movementPattern
        self.primaryMuscles = primaryMuscles
        self.secondaryMuscles = secondaryMuscles
        self.equipment = equipment
        self.loadingType = loadingType
        self.mechanic = mechanic
        self.laterality = laterality
        self.tracking = tracking
        self.icon = icon
        self.equipmentBadge = equipmentBadge
    }

    enum CodingKeys: String, CodingKey {
        case id, name, aliases, equipment, mechanic, laterality, tracking, icon
        case movementPattern = "movement_pattern"
        case primaryMuscles = "primary_muscles"
        case secondaryMuscles = "secondary_muscles"
        case loadingType = "loading_type"
        case equipmentBadge = "equipment_badge"
    }
}

/// GET /v1/exercises.
public struct CustomExerciseList: Decodable, Sendable {
    public var exercises: [CustomExerciseRecord]
}
