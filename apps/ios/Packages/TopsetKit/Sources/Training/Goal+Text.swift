/// The words onboarding and Settings show for each goal and experience level,
/// kept with the enums so both screens say the same thing.
extension Goal {
    public var title: String {
        switch self {
        case .strength: "Strength"
        case .muscle: "Muscle"
        case .general: "General fitness"
        }
    }

    /// The catalog exercise that stands for it in a picture.
    public var liftID: String {
        switch self {
        case .strength: "deadlift"
        case .muscle: "dumbbell-curl"
        case .general: "kettlebell-swing"
        }
    }

    public var detail: String {
        switch self {
        case .strength: "Lift heavier on the big compound lifts"
        case .muscle: "Build muscle with more hard sets"
        case .general: "Build strength and muscle for health"
        }
    }
}

extension Experience {
    public var title: String {
        switch self {
        case .new: "Under a year"
        case .intermediate: "1–3 years"
        case .advanced: "3+ years"
        }
    }
}
