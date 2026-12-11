import Training

/// The words Home shows for readiness, in the house voice: the band's word,
/// and the input that moved the score, or how many days are still needed.
struct ReadinessText: Equatable {
    let title: String
    let detail: String

    init(_ result: ReadinessResult) {
        switch result.band {
        case .green: title = "Recovered"
        case .yellow: title = "Take it steady"
        case .red: title = "Go lighter"
        case .none: title = "Readiness"
        }
        detail = Self.detail(result)
    }

    private static func detail(_ result: ReadinessResult) -> String {
        guard result.band != .none else {
            if result.baselineDays < Readiness.minBaselineDays {
                return "Starts after \(Readiness.minBaselineDays) days of Health data: \(result.baselineDays) so far."
            }
            return "No HRV, resting heart rate or sleep from today yet."
        }
        let downs = result.inputs.filter { $0.effect == .down }
        let ups = result.inputs.filter { $0.effect == .up }
        let moved = (downs.isEmpty ? ups : downs).map(reason)
        guard !moved.isEmpty else { return "Everything near baseline." }
        return moved.joined(separator: ", ") + "."
    }

    /// "HRV 14% under baseline".
    private static func reason(_ input: ReadinessResult.Input) -> String {
        let name =
            switch input.metric {
            case "hrv_ms": "HRV"
            case "resting_hr_bpm": "Resting HR"
            default: "Sleep"
            }
        let side = input.deltaPct < 0 ? "under" : "over"
        return "\(name) \(Int(abs(input.deltaPct)))% \(side) baseline"
    }
}
