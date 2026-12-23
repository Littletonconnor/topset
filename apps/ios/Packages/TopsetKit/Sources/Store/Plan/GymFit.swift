/// What a gym can load.
enum GymFit {
    /// Every piece of equipment the exercise needs is in the gym.
    static func canLoad(_ exercise: CatalogExercise, with equipment: Set<GymEquipment>) -> Bool {
        missingEquipment(exercise, with: equipment).isEmpty
    }

    /// What the exercise needs that the gym lacks, as the catalog names it: ["cable"].
    static func missingEquipment(_ exercise: CatalogExercise, with equipment: Set<GymEquipment>) -> [String] {
        exercise.equipment.filter { !has($0, in: equipment) }
    }

    private static func has(_ need: String, in equipment: Set<GymEquipment>) -> Bool {
        switch need {
        case "bodyweight", "box": true
        case "incline_bench": equipment.contains(.bench)
        case "rope_attachment": equipment.contains(.cable)
        case "plate_loaded_machine": equipment.contains(.machine)
        default: GymEquipment(rawValue: need).map(equipment.contains) ?? false
        }
    }
}
