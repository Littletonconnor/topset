import Training

/// What a new best says while the lifter is still at the bar: the number
/// first, in their unit, and how far it moved. Never praise.
enum RecordText {
    /// Est. max 246 lb, up 6 lb.
    static func detail(_ best: LiveBest) -> String {
        let max = "Est. max \(loadLabel(best.e1rmLb, whole: true))"
        guard loadText(best.upLb, whole: true) != "0" else { return max }
        return "\(max), up \(loadLabel(best.upLb, whole: true))"
    }

    /// What VoiceOver says the moment it's logged: New best, then the detail.
    static func spoken(_ best: LiveBest) -> String {
        "New best. \(detail(best))."
    }
}
