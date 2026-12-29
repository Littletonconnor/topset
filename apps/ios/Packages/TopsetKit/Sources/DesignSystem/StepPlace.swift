import CoreGraphics

/// The whole screen a `SkyStep` fills, and what stands over it.
public struct StepPlace: Equatable, Sendable {
    /// What the status bar and the close button cover.
    public let top: CGFloat
    /// What the buttons and the home indicator cover.
    public let bottom: CGFloat
    public let size: CGSize

    public init(top: CGFloat, bottom: CGFloat, size: CGSize) {
        self.top = top
        self.bottom = bottom
        self.size = size
    }
}
