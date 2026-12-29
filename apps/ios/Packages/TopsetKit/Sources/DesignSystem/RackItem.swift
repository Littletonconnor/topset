import CoreGraphics

/// What stands on a rack's shelf, one for each workout.
public nonisolated enum RackItem: Hashable, Sendable {
    case kettlebell
    /// A running shoe.
    case shoe
    /// A hiking boot.
    case boot
    case wheel
    case goggles
    case stopwatch

    /// The widest gap from the middle of one to the next.
    var apart: CGFloat {
        switch self {
        case .kettlebell: 25
        case .shoe: 40
        case .boot, .goggles: 38
        case .wheel: 35
        case .stopwatch: 32
        }
    }
}
