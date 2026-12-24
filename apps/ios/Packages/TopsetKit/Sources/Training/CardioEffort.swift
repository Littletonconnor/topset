/// How hard a piece of cardio felt, in words. A class has no reps left to
/// count, so it is kept apart from a set's RPE.
public enum CardioEffort: String, Codable, Sendable, CaseIterable, Identifiable {
    case easy, moderate, hard
    case allOut = "all_out"

    public var id: String { rawValue }

    /// "All out".
    public var title: String {
        switch self {
        case .easy: "Easy"
        case .moderate: "Moderate"
        case .hard: "Hard"
        case .allOut: "All out"
        }
    }
}
