import CoreGraphics

/// How large a page's picture stands: small over the rest of a page, or most of a page of its own.
public struct StandRoom: Equatable, Sendable {
    /// The tallest a lifter in a line stands.
    let line: CGFloat
    /// A lifter on their own.
    let alone: CGFloat
    /// Where that one stands across the page.
    let across: CGFloat
    /// A pin at its goal, with its star.
    let pins: CGFloat
    /// The land with nothing on it.
    let land: CGFloat

    /// Under the words of a `SkyHeader`.
    public static let header = Self(line: 116, alone: 150, across: 0.66, pins: 164, land: 72)

    /// Beside the words of a `SkyHeader`, which take the other side.
    static let beside = Self(line: 116, alone: 164, across: 0.79, pins: 164, land: 72)

    /// On a `SkyStep`, on a screen this tall.
    static func step(_ height: CGFloat) -> Self {
        Self(
            line: min(height * 0.27, 230), alone: min(height * 0.29, 250), across: 0.5, pins: min(height * 0.37, 320),
            land: min(height * 0.29, 250))
    }
}
