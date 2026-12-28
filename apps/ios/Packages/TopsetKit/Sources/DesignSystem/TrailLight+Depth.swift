import SwiftUI

/// The colours that give the pictures depth: ground darkening toward your
/// feet, air between the mountains, and light on steel.
extension TrailLight {
    /// The ground at the very front.
    var deepGround: Color {
        switch self {
        case .day: Self.color(0x123E47)
        case .dusk: Self.color(0x180F3A)
        case .night: Self.color(0x081230)
        }
    }

    /// The air low between the mountains.
    var haze: Color {
        switch self {
        case .day: Self.color(0xDDEFE6)
        case .dusk: Self.color(0xC24F45)
        case .night: Self.color(0x3A65B2)
        }
    }

    /// A bar, a pin or a plate's hub.
    var steel: SteelInks {
        switch self {
        case .day: SteelInks(bright: Self.color(0xDCEBF0), face: Self.color(0x7FA0AE), dark: Self.color(0x36535F))
        case .dusk: SteelInks(bright: Self.color(0xFFE2CC), face: Self.color(0xA87FA8), dark: Self.color(0x553A72))
        case .night: SteelInks(bright: Self.color(0xE3ECFF), face: Self.color(0x7F9BD2), dark: Self.color(0x34508C))
        }
    }

    /// A running track, from its far edge to your feet.
    var clay: [Color] {
        switch self {
        case .day: [Self.color(0xE07A55), Self.color(0xB9482F)]
        case .dusk: [Self.color(0xD9577A), Self.color(0x8A2C5E)]
        case .night: [Self.color(0x4A6FC4), Self.color(0x243C84)]
        }
    }

    /// How strongly the plate lights the land: the moon less than the sun.
    var strength: Double { self == .night ? 0.18 : 0.28 }
}

/// Steel in the plate's light, from its bright edge to its dark one.
struct SteelInks {
    let bright: Color
    let face: Color
    let dark: Color
}
