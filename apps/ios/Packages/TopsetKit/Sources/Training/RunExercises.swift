// The catalog's runs: the exercises a run is logged as.
// The ids match RUN_EXERCISES in packages/training/src/runRecords.ts.

public enum RunExercises {
    /// The exercises a run is logged as, outside first.
    public static let ids = ["outdoor-run", "treadmill-run", "curved-treadmill-run"]
    public static let outdoor = "outdoor-run"
    public static let treadmill = "treadmill-run"

    public static func isRun(_ exerciseID: String) -> Bool { ids.contains(exerciseID) }
}
