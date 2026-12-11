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

    public var detail: String {
        switch self {
        case .strength: "Move more weight on the big lifts"
        case .muscle: "Build size with more volume"
        case .general: "Stay strong and healthy"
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
