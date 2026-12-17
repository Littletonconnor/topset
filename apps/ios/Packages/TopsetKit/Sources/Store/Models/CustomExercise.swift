import Contracts
import Foundation
import SwiftData
import Training

/// An exercise the lifter made in the exercise chooser. It carries the
/// catalog's fields, so volume, progression and logging treat it like any
/// catalog row; `Catalog` finds it by id once registered.
@Model
public final class CustomExercise {
    /// "cx_" and a ULID.
    @Attribute(.unique) public var id: String
    public var name: String
    /// The schema's vocabulary: "squat", "horizontal_push".
    public var movementPattern: String
    /// "quads", "chest".
    public var primaryMuscle: String
    /// The main implement: "barbell", "smith_machine".
    public var equipment: String
    var loadingTypeRaw: String
    var mechanicRaw: String
    var lateralityRaw: String
    var trackingRaw: String
    /// The drawing: "squat", "horizontal-press".
    public var icon: String
    /// "barbell", "smith".
    public var equipmentBadge: String
    public var createdAt: Date

    public init(
        id: String = CustomExerciseID().rawValue,
        name: String,
        movementPattern: String,
        primaryMuscle: String,
        equipment: String,
        traits: ExerciseTraits,
        mechanic: Mechanic,
        icon: String,
        equipmentBadge: String,
        at date: Date = .now
    ) {
        self.id = id
        self.name = name
        self.movementPattern = movementPattern
        self.primaryMuscle = primaryMuscle
        self.equipment = equipment
        loadingTypeRaw = traits.loadingType.rawValue
        mechanicRaw = mechanic.rawValue
        lateralityRaw = traits.laterality.rawValue
        trackingRaw = traits.tracking.rawValue
        self.icon = icon
        self.equipmentBadge = equipmentBadge
        createdAt = date
    }

    /// As the rest of the app reads exercises.
    public var exercise: CatalogExercise {
        CatalogExercise(
            id: id, name: name, primaryMuscles: [primaryMuscle], equipment: [equipment],
            loadingType: LoadingType(rawValue: loadingTypeRaw) ?? .machine,
            mechanic: Mechanic(rawValue: mechanicRaw) ?? .compound,
            laterality: Laterality(rawValue: lateralityRaw) ?? .bilateral,
            tracking: Tracking(rawValue: trackingRaw) ?? .weightReps,
            equipmentBadge: equipmentBadge, icon: icon, distanceUnit: Self.distanceUnit(trackingRaw))
    }

    /// A custom exercise's distance scale, as the server gives it: yards or
    /// metres for a carry, miles or kilometres for cardio, none otherwise.
    static func distanceUnit(_ tracking: String) -> DistanceUnit? {
        switch Tracking(rawValue: tracking) {
        case .weightDistance: .short
        case .distanceTime: .long
        default: nil
        }
    }

    /// As the server stores it, or nil when its id is not a valid one.
    var record: CustomExerciseRecord? {
        guard let id = CustomExerciseID(rawValue: id) else { return nil }
        return CustomExerciseRecord(
            id: id, name: name, movementPattern: movementPattern, primaryMuscles: [primaryMuscle],
            equipment: [equipment], loadingType: loadingTypeRaw, mechanic: mechanicRaw, laterality: lateralityRaw,
            tracking: trackingRaw, icon: icon, equipmentBadge: equipmentBadge)
    }

    /// A copy of one the server holds, for a phone restoring.
    convenience init?(_ record: CustomExerciseRecord, at date: Date = .now) {
        guard let muscle = record.primaryMuscles.first, let equipment = record.equipment.first,
            let tracking = Tracking(rawValue: record.tracking), let loading = LoadingType(rawValue: record.loadingType),
            let laterality = Laterality(rawValue: record.laterality), let mechanic = Mechanic(rawValue: record.mechanic)
        else { return nil }
        self.init(
            id: record.id.rawValue, name: record.name, movementPattern: record.movementPattern, primaryMuscle: muscle,
            equipment: equipment,
            traits: ExerciseTraits(tracking: tracking, loadingType: loading, laterality: laterality),
            mechanic: mechanic, icon: record.icon, equipmentBadge: record.equipmentBadge, at: date)
    }
}
