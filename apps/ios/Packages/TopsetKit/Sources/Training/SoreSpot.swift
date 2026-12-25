/// Where a lift hurts: a joint, or the muscle it works.
public enum SoreSpot: String, Codable, Sendable, CaseIterable {
    case shoulder, elbow, wrist
    case lowerBack = "lower_back"
    case hip, knee, ankle, neck
    case muscle

    /// The places a lift can hurt, most likely first: at most three joints,
    /// then its main muscle, unless one of the joints already names it.
    public static func spots(pattern: String, mainMuscle: String?) -> [SoreSpot] {
        let joints = joints(pattern)
        return namesJoint(mainMuscle, among: joints) ? joints : joints + [.muscle]
    }

    private static func joints(_ pattern: String) -> [SoreSpot] {
        switch pattern {
        case "horizontal_push", "incline_push", "decline_push", "vertical_push", "dip", "chest_fly", "vertical_pull",
            "front_raise", "pullover":
            [.shoulder, .elbow, .wrist]
        case "horizontal_pull": [.lowerBack, .shoulder, .elbow]
        case "elbow_flexion", "elbow_extension": [.elbow, .wrist, .shoulder]
        case "wrist", "grip": [.wrist, .elbow]
        case "lateral_raise", "rear_delt_fly", "upright_row", "shoulder_rotation", "shrug", "neck": [.shoulder, .neck]
        case "squat", "lunge", "jump": [.knee, .hip, .lowerBack]
        case "knee_extension", "knee_flexion": [.knee, .hip]
        case "hinge", "hip_extension": [.lowerBack, .hip, .knee]
        case "hip_abduction", "hip_adduction": [.hip, .knee]
        case "calf_raise", "ankle_dorsiflexion": [.ankle, .knee]
        case "olympic", "throw", "carry": [.lowerBack, .shoulder, .wrist]
        default: pattern.hasPrefix("core_") ? [.lowerBack, .hip] : []
        }
    }

    /// "Shoulder" and "front delts" are the same answer to someone in the gym.
    private static func namesJoint(_ muscle: String?, among joints: [SoreSpot]) -> Bool {
        switch muscle.flatMap(Muscle.init(rawValue:)) {
        case .frontDelts, .sideDelts, .rearDelts: joints.contains(.shoulder)
        case .lowerBack: joints.contains(.lowerBack)
        case .hipFlexors: joints.contains(.hip)
        case .neck: joints.contains(.neck)
        case nil: true
        default: false
        }
    }
}

/// Bringing a lift back after it hurt: lighter first, and a step up each
/// workout that goes well. Strength holds for about four weeks away, so this
/// is for the sore spot, not lost muscle.
public enum WayBack {
    /// What each workout back lifts, as a share of the load it hurt at.
    public static let shares = [0.6, 0.75, 0.9, 1]
    /// How much lighter than usual the lift standing in starts.
    public static let easePct = -20
    /// Days on the other lift before asking, and before asking again.
    public static let days = 7
    /// Days when the same lift has hurt before.
    public static let daysAgain = 14

    /// The load of every workout back, rounded down to the gym, never heavier than where it stopped.
    public static func loads(from loadLb: Double, loadingType: LoadingType, gym: GymInput) -> [Double] {
        shares.map { share in
            guard share < 1 else { return loadLb }
            return min(loadLb, Loads.snap(loadLb * share, loadingType: loadingType, gym: gym, mode: .down))
        }
    }

    /// Reps for a lift with no weight to take off: at least one.
    public static func reps(from reps: Int, share: Double) -> Int {
        max(1, Int((Double(reps) * share).rounded(.down)))
    }
}
