import Foundation
import Training

/// One exercise from the seed catalog (packages/catalog/exercises.json), or
/// one the lifter made, which carries the same fields.
public struct CatalogExercise: Codable, Hashable, Sendable, Identifiable {
    /// A slug that never changes, "barbell-bench-press", or "cx_" and a ULID for a custom one.
    public let id: String
    public let name: String
    public let aliases: [String]
    public let primaryMuscles: [String]
    public let secondaryMuscles: [String]
    public let equipment: [String]
    public let loadingType: LoadingType
    public let mechanic: Mechanic
    public let laterality: Laterality
    public let tracking: Tracking
    public let equipmentBadge: String?
    /// The schema's drawing family: "squat", "horizontal-press".
    public let icon: String?
    /// The catalog's movement: "hinge", "squat", "horizontal_push". Nil on
    /// custom exercises saved before it was read.
    public let movementPattern: String?
    /// How the exercise's distance reads: yards for a carry, miles for a run,
    /// metres for a rower. Nil for exercises without distance.
    public let distanceUnit: DistanceUnit?

    public init(
        id: String,
        name: String,
        aliases: [String] = [],
        primaryMuscles: [String] = [],
        secondaryMuscles: [String] = [],
        equipment: [String] = [],
        loadingType: LoadingType,
        mechanic: Mechanic,
        laterality: Laterality,
        tracking: Tracking,
        equipmentBadge: String? = nil,
        icon: String? = nil,
        movementPattern: String? = nil,
        distanceUnit: DistanceUnit? = nil
    ) {
        self.id = id
        self.name = name
        self.aliases = aliases
        self.primaryMuscles = primaryMuscles
        self.secondaryMuscles = secondaryMuscles
        self.equipment = equipment
        self.loadingType = loadingType
        self.mechanic = mechanic
        self.laterality = laterality
        self.tracking = tracking
        self.equipmentBadge = equipmentBadge
        self.icon = icon
        self.movementPattern = movementPattern
        self.distanceUnit = distanceUnit
    }

    /// The distance scale, short (yards) when the catalog names none.
    public var scale: DistanceUnit { distanceUnit ?? .short }

    /// The set table's columns for this exercise, logged in `loadMode`.
    public func columns(_ loadMode: LoadMode) -> SetColumns {
        SetColumns(tracking: tracking, loadMode: loadMode, scale: scale)
    }

    /// "185 × 8, 8, 8 @ 8" or "0:45, 0:50": last time's working sets in this
    /// exercise's columns.
    public func lastTimeText(_ sets: [SetInput]) -> String? {
        Prefill.lastTimeText(sets, columns: columns(of: sets))
    }

    /// The columns logged sets read in: with weight when any carries some.
    public func columns(of sets: [SetInput]) -> SetColumns {
        let loaded = sets.contains { ($0.loadLb ?? 0) > 0 }
        let mode = LoadMode.of(traits, chosen: nil, loaded: loaded, isNew: false)
        // A lift counted in reps that was done for time, as in a HIIT workout.
        let timed = tracking.canGoForTime && sets.contains(where: \.isTimed)
        return timed ? SetColumns(tracking: .weightTime, loadMode: mode, scale: scale) : columns(mode)
    }

    /// Loaded on the gym's straight bar, so the bar's weight is known and the
    /// plates for each side can be worked out. An EZ bar, a trap bar or a
    /// landmine loads like a barbell but weighs something else.
    public var usesStraightBar: Bool { loadingType == .barbell && equipment.first == "barbell" }

    public var traits: ExerciseTraits {
        ExerciseTraits(tracking: tracking, loadingType: loadingType, laterality: laterality)
    }

    /// The exercise as the training math reads it, for volume per muscle.
    public var input: ExerciseInput {
        ExerciseInput(
            id: id, primaryMuscles: primaryMuscles, secondaryMuscles: secondaryMuscles, loadingType: loadingType,
            laterality: laterality, tracking: tracking)
    }

    /// False for a run, a ride, a class or any other cardio, which is tracked on its own and never in a workout.
    public var isLift: Bool { !CardioExercises.isCardio(id) }

    /// What the exercise records, when it isn't weight and reps: "Hold",
    /// "Weighted hold", "Carry", "Cardio", "Assisted". The picker shows it
    /// in blue under the name.
    public var typeLabel: String? {
        switch tracking {
        case .time: String(localized: "Hold")
        case .weightTime: String(localized: "Weighted hold")
        case .weightDistance: String(localized: "Carry")
        case .distanceTime: isLift ? String(localized: "Distance and time") : String(localized: "Cardio")
        case .assistedReps: String(localized: "Assisted")
        case .weightReps, .reps: nil
        }
    }

    /// "Chest · Barbell": the line under the name in the picker. A word the
    /// blue type label already says is left out, so a rower reads "Cardio"
    /// once, not three times.
    public var detail: String {
        var parts: [String] = []
        for part in [primaryMuscles.first, equipmentBadge].compactMap({ $0.map(Self.words) })
        where !part.isEmpty && part != typeLabel && !parts.contains(part) {
            parts.append(part)
        }
        return parts.joined(separator: " · ")
    }

    /// "Hamstrings, glutes": what the lift trains.
    public var muscles: String { Self.list(primaryMuscles) }

    /// "Lower back, forearms": what else works; empty when nothing does.
    public var helperMuscles: String { Self.list(secondaryMuscles) }

    private static func list(_ muscles: [String]) -> String {
        let text = muscles.map { words($0).lowercased() }.joined(separator: ", ")
        return text.prefix(1).uppercased() + text.dropFirst()
    }

    private static func words(_ slug: String) -> String {
        let spaced = slug.replacing("_", with: " ").replacing("-", with: " ")
        return spaced.prefix(1).uppercased() + spaced.dropFirst()
    }
}
