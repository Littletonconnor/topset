// What counts as cardio, in one list: rides, machines, classes and swims beside
// the runs and walks. Cardio is a day trained and never lifting: it adds no hard
// sets, and a day of only cardio is not a day of lifting.
// Ported from packages/training/src/cardio.ts; both run cardio.json.

/// Which cardio an exercise is.
public enum CardioFamily: String, Codable, Sendable, CaseIterable {
    case run, walk
    /// Indoors and out. Its miles never join the miles on foot.
    case ride
    /// Every other machine, class, swim and outing.
    case other
}

public enum CardioExercises {
    public static let rideIDs = [
        "spin-bike", "stationary-bike", "assault-bike", "outdoor-cycling", "recumbent-bike", "bike-sprint",
        "air-bike-intervals", "air-bike-arms-only", "mountain-biking", "gravel-ride",
    ]

    public static let otherIDs = [
        "rowing-machine", "rowing-intervals", "outdoor-rowing", "elliptical", "lateral-elliptical",
        "backward-elliptical", "arc-trainer", "stair-climber", "stair-climber-intervals", "stepper-machine",
        "recumbent-stepper", "vertical-climber", "versa-climber-intervals", "jacob-s-ladder", "upper-body-ergometer",
        "standing-arm-bike", "ski-erg", "ski-erg-intervals", "cross-country-skiing", "jump-rope", "hiit-class",
        "dance-class", "mixed-cardio", "step-aerobics", "heavy-bag", "shadowboxing", "swimming", "swim-intervals",
        "open-water-swim", "kickboard-swim", "pool-running", "easy-run", "tempo-run", "track-intervals",
        "treadmill-intervals", "treadmill-incline-run",
    ]

    /// Every exercise that is cardio.
    public static let ids = CardioFamily.allCases.flatMap(ids(of:))

    private static let families: [String: CardioFamily] = CardioFamily.allCases.reduce(into: [:]) { all, family in
        for id in ids(of: family) { all[id] = family }
    }

    public static func ids(of family: CardioFamily) -> [String] {
        switch family {
        case .run: RunExercises.ids
        case .walk: RunExercises.walkIDs
        case .ride: rideIDs
        case .other: otherIDs
        }
    }

    /// Nil for a lift.
    public static func family(_ exerciseID: String) -> CardioFamily? { families[exerciseID] }

    /// True for a run, walk, ride, class, swim or cardio machine.
    public static func isCardio(_ exerciseID: String) -> Bool { families[exerciseID] != nil }

    /// True for a run or a walk, the ones measured in miles and mile time.
    public static func isOnFoot(_ exerciseID: String) -> Bool {
        RunExercises.isRun(exerciseID) || RunExercises.isWalk(exerciseID)
    }
}
