import CoreGraphics

/// A scene from nearer, so part of the lifter fills it.
public struct CloseUp: Equatable, Sendable {
    let across: CGFloat
    let share: CGFloat
    let sink: CGFloat

    /// - Parameters:
    ///   - across: where the lifter is, from 0 to 1.
    ///   - share: how tall the drawing is, in heights of the picture.
    ///   - sink: how far under the picture's ground their feet are, in heights of it.
    public init(across: CGFloat, share: CGFloat, sink: CGFloat) {
        self.across = across
        self.share = share
        self.sink = sink
    }
}
