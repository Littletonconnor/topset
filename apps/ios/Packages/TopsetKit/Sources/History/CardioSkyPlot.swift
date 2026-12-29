import CoreGraphics

/// Where a run's flags stand along the road: up to the lifter on the right, no
/// further apart than a time on one needs, however many there are.
nonisolated struct CardioSkyPlot: Equatable, Sendable {
    /// From one flag's pole to the next.
    let pitch: CGFloat
    /// Each pole, across.
    let poles: [CGFloat]
    /// The lifter's middle, across.
    let lifter: CGFloat

    static let height: CGFloat = 176
    /// The tallest flag, and the shortest as a share of it.
    static let tallest: CGFloat = 150
    static let figure: CGFloat = 132
    static let leading: CGFloat = 16
    /// The lifter's own ground.
    static let trailing: CGFloat = 110
    static let widestPitch: CGFloat = 46
    /// Between a flag's cloth and the next pole.
    static let gap: CGFloat = 1
    /// The plate's middle over the ground, behind the lifter.
    static let plate: CGFloat = 78

    init(count: Int, width: CGFloat) {
        let room = max(width - Self.leading - Self.trailing, 1)
        let pitch = min(room / CGFloat(max(count, 1)), Self.widestPitch)
        self.pitch = pitch
        poles = (0..<count).map { Self.leading + CGFloat($0) * pitch }
        lifter = width - 64
    }

    var flagWidth: CGFloat { pitch - Self.gap }
}
