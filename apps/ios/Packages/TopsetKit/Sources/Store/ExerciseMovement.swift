import Training

/// The movements the New exercise form offers, each with what it implies for
/// the math and the drawing. Values are the schema's vocabulary.
public enum ExerciseMovement: String, CaseIterable, Sendable, Identifiable {
    case squat, hinge, lunge, flatPress, inclinePress, overheadPress, row, pulldown, fly, raise, curl
    case tricepsExtension, legExtension, legCurl, hipThrust, calfRaise, core, shrug

    public var id: String { rawValue }

    /// "Overhead press".
    public var name: String {
        switch self {
        case .squat: "Squat"
        case .hinge: "Hinge"
        case .lunge: "Lunge or split squat"
        case .flatPress: "Flat press"
        case .inclinePress: "Incline press"
        case .overheadPress: "Overhead press"
        case .row: "Row"
        case .pulldown: "Pull-down or pull-up"
        case .fly: "Fly"
        case .raise: "Raise"
        case .curl: "Curl"
        case .tricepsExtension: "Triceps extension"
        case .legExtension: "Leg extension"
        case .legCurl: "Leg curl"
        case .hipThrust: "Hip thrust or bridge"
        case .calfRaise: "Calf raise"
        case .core: "Core"
        case .shrug: "Shrug"
        }
    }

    /// The schema's movement_pattern, the icon family and the design system's drawing.
    var pattern: (movement: String, icon: String, drawing: String) {
        switch self {
        case .squat: ("squat", "squat", "back-squat")
        case .hinge: ("hinge", "hinge", "deadlift-barbell")
        case .lunge: ("lunge", "lunge", "lunge")
        case .flatPress: ("horizontal_push", "horizontal-press", "bench-press-barbell")
        case .inclinePress: ("incline_push", "incline-press", "incline-press-barbell")
        case .overheadPress: ("vertical_push", "vertical-press", "overhead-press-barbell")
        case .row: ("horizontal_pull", "horizontal-pull", "barbell-row")
        case .pulldown: ("vertical_pull", "vertical-pull", "lat-pulldown")
        case .fly: ("chest_fly", "fly", "cable-fly")
        case .raise: ("lateral_raise", "raise", "lateral-raise-dumbbell")
        case .curl: ("elbow_flexion", "curl", "dumbbell-curl")
        case .tricepsExtension: ("elbow_extension", "triceps-extension", "triceps-pushdown")
        case .legExtension: ("knee_extension", "leg-extension", "leg-extension")
        case .legCurl: ("knee_flexion", "leg-curl", "lying-leg-curl")
        case .hipThrust: ("hip_extension", "hip-thrust", "hip-thrust")
        case .calfRaise: ("calf_raise", "calf-raise", "standing-calf-raise")
        case .core: ("core_flexion", "core", "crunch")
        case .shrug: ("shrug", "shrug", "shrug-barbell")
        }
    }

    /// The design system's drawing of this movement.
    public var drawing: String { pattern.drawing }

    /// The design system's drawing for an exercise without one of its own,
    /// such as one the lifter made, from its icon family.
    public static func drawing(forIcon icon: String?) -> String {
        allCases.first { $0.pattern.icon == icon }?.pattern.drawing ?? icon.flatMap { otherFamilies[$0] } ?? "other"
    }

    /// Catalog icon families no movement here uses, with the drawing that stands for them.
    private static let otherFamilies = [
        "dip": "dip", "carry": "farmers-carry", "abduction": "hip-abduction-machine", "cardio": "run",
    ]

    public var mechanic: Mechanic {
        switch self {
        case .squat, .hinge, .lunge, .flatPress, .inclinePress, .overheadPress, .row, .pulldown, .hipThrust:
            .compound
        case .fly, .raise, .curl, .tricepsExtension, .legExtension, .legCurl, .calfRaise, .core, .shrug:
            .isolation
        }
    }

    /// The muscle it mostly works, as the form's first guess.
    public var muscle: String {
        switch self {
        case .squat, .lunge, .legExtension: "quads"
        case .hinge, .legCurl: "hamstrings"
        case .flatPress, .fly: "chest"
        case .inclinePress: "upper_chest"
        case .overheadPress: "front_delts"
        case .row: "upper_back"
        case .pulldown: "lats"
        case .raise: "side_delts"
        case .curl: "biceps"
        case .tricepsExtension: "triceps"
        case .hipThrust: "glutes"
        case .calfRaise: "calves"
        case .core: "abs"
        case .shrug: "traps"
        }
    }

    /// Every muscle a lifter can name as the main one, in the schema's words.
    public static let muscles = [
        "chest", "upper_chest", "front_delts", "side_delts", "rear_delts", "triceps", "biceps", "brachialis",
        "forearms", "lats", "upper_back", "traps", "lower_back", "abs", "obliques", "quads", "hamstrings", "glutes",
        "adductors", "abductors", "calves", "hip_flexors",
    ]
}
