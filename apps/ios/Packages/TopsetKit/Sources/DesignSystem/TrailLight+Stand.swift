import SwiftUI

/// What a cup stands on: a podium's blocks, the shelves and the posts of the rack, lit from the upper left.
extension TrailLight {
    /// From the lit side to the shaded one.
    var stand: [Color] {
        switch self {
        case .day: [0x2F6E7A, 0x1D5060, 0x123743].map(Self.color)
        case .dusk: [0x5E3A82, 0x3B2160, 0x231145].map(Self.color)
        case .night: [0x2F529A, 0x1B3674, 0x0F1F4B].map(Self.color)
        }
    }

    /// The top of a block, which faces the light.
    var standTop: [Color] {
        switch self {
        case .day: [0x5E9FA5, 0x3A7E88].map(Self.color)
        case .dusk: [0x9A6BB0, 0x6C4490].map(Self.color)
        case .night: [0x6C90D8, 0x4066B2].map(Self.color)
        }
    }
}
