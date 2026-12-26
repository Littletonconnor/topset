import CoreGraphics

/// Where a cardio page's bars stand: up to the lifter on the right, no wider
/// than a few bars need, however many there are.
nonisolated struct CardioSkyPlot: Equatable, Sendable {
    /// From one bar's middle to the next.
    let pitch: CGFloat
    /// The middle of each bar, across.
    let middles: [CGFloat]
    /// The lifter's middle, across.
    let lifter: CGFloat

    static let height: CGFloat = 206
    /// The tallest bar, with room over it for its time.
    static let tallest: CGFloat = 132
    static let figure: CGFloat = 104
    /// The lifter alone, with no bars.
    static let figureAlone: CGFloat = 176
    static let leading: CGFloat = 26
    /// The lifter's own ground.
    static let trailing: CGFloat = 106
    static let widestPitch: CGFloat = 40
    /// How much of its pitch a bar fills.
    static let fill: CGFloat = 0.68
    /// The plate's middle over the ground.
    static let plate: CGFloat = 130

    init(count: Int, width: CGFloat) {
        let room = max(width - Self.leading - Self.trailing, 1)
        let pitch = min(room / CGFloat(max(count, 1)), Self.widestPitch)
        self.pitch = pitch
        let end = width - Self.trailing
        middles = (0..<count).map { end - (CGFloat(count - $0) - 0.5) * pitch }
        lifter = count > 0 ? width - 56 : width * 0.68
    }

    var barWidth: CGFloat { pitch * Self.fill }
}
