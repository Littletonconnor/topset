/// Where a lifter does an exercise.
enum ScenePlace: Equatable {
    /// Out on the land, as every lift is drawn.
    case land
    case treadmill
    /// By the gym's window, on a machine or in a class.
    case gym
    case pool

    /// Bikes that stay put, cardio machines and classes; swims in a pool.
    init(exerciseID: String, drawing: String) {
        if exerciseID.contains("treadmill"), ["run", "walk"].contains(drawing) {
            self = .treadmill
        } else if drawing == "swim", exerciseID != "open-water-swim" {
            self = .pool
        } else if Self.gymDrawings.contains(drawing) || Self.classes.contains(exerciseID) {
            self = .gym
        } else {
            self = .land
        }
    }

    private static let gymDrawings: Set = [
        "bike", "rower", "elliptical", "stair-climber", "ski-erg", "boxing", "jump-rope", "arm-bike",
        "vertical-climber", "jacobs-ladder",
    ]
    private static let classes: Set = ["hiit-class", "dance-class", "mixed-cardio", "step-aerobics"]
}
