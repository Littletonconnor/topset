// The catalog's runs and walks: the exercises each is logged as.
// The ids match RUN_EXERCISES and WALK_EXERCISES in packages/training/src/runRecords.ts.

public enum RunExercises {
    /// The exercises a run is logged as, outside first.
    public static let ids = ["outdoor-run", "treadmill-run", "curved-treadmill-run"]
    public static let outdoor = "outdoor-run"
    public static let treadmill = "treadmill-run"

    /// The exercises a walk is logged as, outside first. A hike counts as a walk.
    public static let walkIDs = ["walk", "treadmill-walk", "incline-treadmill-walk", "hike"]
    public static let walk = "walk"
    public static let treadmillWalk = "treadmill-walk"
    public static let hike = "hike"

    public static func isRun(_ exerciseID: String) -> Bool { ids.contains(exerciseID) }
    public static func isWalk(_ exerciseID: String) -> Bool { walkIDs.contains(exerciseID) }

    /// The exercise Log a run saves: a run or a walk, outside or on a treadmill.
    public static func logged(walking: Bool, treadmill: Bool) -> String {
        switch (walking, treadmill) {
        case (false, false): outdoor
        case (false, true): Self.treadmill
        case (true, false): walk
        case (true, true): treadmillWalk
        }
    }

    /// The exercises of one kind: runs, or walks.
    public static func ids(walks: Bool) -> [String] { walks ? walkIDs : ids }
}
