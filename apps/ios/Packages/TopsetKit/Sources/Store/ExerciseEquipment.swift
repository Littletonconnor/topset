import Training

/// The implements the New exercise form offers, with the loading type that
/// picks the weight step and the badge shown under the name.
public enum ExerciseEquipment: String, CaseIterable, Sendable, Identifiable {
    case barbell, dumbbell, machine, cable, bodyweight, kettlebell, smithMachine, plateLoaded, band

    public var id: String { rawValue }

    public var name: String {
        switch self {
        case .barbell: "Barbell"
        case .dumbbell: "Dumbbells"
        case .machine: "Machine"
        case .cable: "Cable"
        case .bodyweight: "Bodyweight"
        case .kettlebell: "Kettlebell"
        case .smithMachine: "Smith machine"
        case .plateLoaded: "Plate-loaded machine"
        case .band: "Band"
        }
    }

    /// The schema's equipment value, its loading type and its badge.
    var schema: (equipment: String, loading: LoadingType, badge: String) {
        switch self {
        case .barbell: ("barbell", .barbell, "barbell")
        case .dumbbell: ("dumbbell", .dumbbell, "dumbbell")
        case .machine: ("machine", .machine, "machine")
        case .cable: ("cable", .cable, "cable")
        case .bodyweight: ("bodyweight", .bodyweight, "bodyweight")
        case .kettlebell: ("kettlebell", .dumbbell, "kettlebell")
        case .smithMachine: ("smith_machine", .machine, "smith")
        case .plateLoaded: ("plate_loaded_machine", .machine, "machine")
        case .band: ("band", .bodyweight, "band")
        }
    }

    /// Bodyweight and band work log reps, with added load optional; the rest log weight and reps.
    var tracking: Tracking {
        self == .bodyweight || self == .band ? .reps : .weightReps
    }
}
