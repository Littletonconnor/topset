import Training

/// Turning the Digital Crown on one of a set's numbers: each click is the
/// next weight the gym can load, one rep, or a step of time or distance.
public struct SetDial: Sendable {
    public var gym: GymInput
    public var unit: WeightUnit
    public var loadingType: LoadingType

    public init(gym: GymInput, unit: WeightUnit, loadingType: LoadingType) {
        self.gym = gym
        self.unit = unit
        self.loadingType = loadingType
    }

    /// The figure after `clicks` on `column`, down for a negative count.
    public func turn(_ figure: SetInput, _ column: SetColumns.Column, by clicks: Int) -> SetInput {
        var turned = figure
        for _ in 0..<abs(clicks) { step(&turned, column, up: clicks > 0) }
        return turned
    }

    private func step(_ figure: inout SetInput, _ column: SetColumns.Column, up: Bool) {
        switch column {
        case .load:
            // Just past the weight now, so the snap lands on the next one the gym has.
            let nudge = 0.01
            let target = (figure.loadLb ?? 0) + (up ? nudge : -nudge)
            figure.loadLb = Loads.snap(max(0, target), loadingType: loadingType, gym: gym, mode: up ? .up : .down)
        case .reps:
            figure.reps = min(max((figure.reps ?? 0) + (up ? 1 : -1), 1), 100)
        case .time:
            figure.durationS = min(max((figure.durationS ?? 0) + (up ? 5 : -5), 5), 36_000)
        case .distance(let scale):
            let size: Double =
                switch scale {
                case .short: 5
                case .long: 0.1
                case .metres: 50
                }
            let shown = scale.value(ofMetres: figure.distanceM ?? 0, unit: unit) + (up ? size : -size)
            figure.distanceM = scale.metres(fromValue: max(size, shown), unit: unit)
        }
    }
}
