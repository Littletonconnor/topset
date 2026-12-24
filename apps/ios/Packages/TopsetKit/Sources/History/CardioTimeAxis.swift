import Training

/// The hours beside the time chart: at most four lines, each a round number.
nonisolated struct CardioTimeAxis: Equatable {
    /// Seconds between lines.
    let step: Double
    /// Seconds at the top of the chart.
    let top: Double

    /// - Parameter longest: the longest week, in seconds.
    init(longest: Double) {
        let steps: [Double] = [10, 20, 30, 60, 120, 180, 240, 300, 360, 480, 600, 720].map { $0 * 60 }
        step = steps.first { longest <= $0 * 3 } ?? (longest / 3 / 3600).rounded(.up) * 3600
        top = max(1, (longest / step).rounded(.up)) * step
    }

    /// Every line above the floor, lowest first.
    var lines: [Double] { (1...Int((top / step).rounded())).map { Double($0) * step } }
}
