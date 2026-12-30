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
    /// A weight plate, as wide as its shelf has room for.
    case plate

    /// The widest gap from the middle of one to the next.
    var apart: CGFloat {
        switch self {
        case .kettlebell: 25
        case .shoe: 40
        case .boot, .goggles: 38
        case .wheel: 35
        case .stopwatch: 32
        case .plate: 26
        }
    }

    /// From the shelf to its top.
    var tall: CGFloat {
        switch self {
        case .kettlebell, .plate: 32
        case .shoe: 26
        case .boot: 28
        case .wheel: 34
        case .goggles: 20
        case .stopwatch: 36
        }
    }
}
