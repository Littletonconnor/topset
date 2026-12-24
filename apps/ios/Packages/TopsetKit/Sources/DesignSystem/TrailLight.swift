import SwiftUI

/// The light on the trail, by the time of day where the lifter is. The
/// scenery's colours belong to the picture, not to the app's palette, so
/// they are the same in light and dark mode.
public enum TrailLight: Sendable, CaseIterable {
    case day, dusk, night

    /// The hours when the light changes, in order.
    public nonisolated static let turns = [5, 7, 17, 20]

    public init(hour: Int) {
        switch hour {
        case 7..<17: self = .day
        case 5..<7, 17..<20: self = .dusk
        default: self = .night
        }
    }

    public init(at date: Date, calendar: Calendar = .current) {
        self.init(hour: calendar.component(.hour, from: date))
    }

    /// The sky in flat bands, from the top down.
    var sky: [Color] {
        switch self {
        case .day: [0x8FCBEA, 0xA9D8EC, 0xC6E5EC, 0xE4F1E6].map(Self.color)
        case .dusk: [0x3B2A6B, 0x7A3C7E, 0xC4527A, 0xF2836B].map(Self.color)
        case .night: [0x0B1740, 0x12265A, 0x1B3876, 0x2A5096].map(Self.color)
        }
    }

    /// The sun or the moon, as a weight plate.
    var plate: PlateInks {
        switch self {
        case .day: PlateInks(rim: Self.color(0xFFE9A6), face: Self.color(0xF8CF6A), hub: Self.color(0xE9A93E))
        case .dusk: PlateInks(rim: Self.color(0xFFD98C), face: Self.color(0xFFB567), hub: Self.color(0xF47F55))
        case .night: PlateInks(rim: Self.color(0xF0F4FF), face: Self.color(0xC9D7FA), hub: Self.color(0x93ACE4))
        }
    }

    /// The mountains at the back.
    var far: LitInks {
        switch self {
        case .day: LitInks(lit: Self.color(0x7FB7C4), shade: Self.color(0x4F8FA6))
        case .dusk: LitInks(lit: Self.color(0xC0507A), shade: Self.color(0x7C3576))
        case .night: LitInks(lit: Self.color(0x3C64AE), shade: Self.color(0x22417F))
        }
    }

    /// The nearer hills, and the rock a path climbs.
    var near: LitInks {
        switch self {
        case .day: LitInks(lit: Self.color(0x3F8E84), shade: Self.color(0x1F6468))
        case .dusk: LitInks(lit: Self.color(0x6A2F74), shade: Self.color(0x3B2160))
        case .night: LitInks(lit: Self.color(0x1F3D7C), shade: Self.color(0x122757))
        }
    }

    /// The ground at your feet, dark enough for white words.
    public var ground: Color {
        switch self {
        case .day: Self.color(0x17474F)
        case .dusk: Self.color(0x1E1444)
        case .night: Self.color(0x0A1536)
        }
    }

    /// The light along the top of the ground.
    var edge: Color {
        switch self {
        case .day: Self.color(0x7FC4AE)
        case .dusk: Self.color(0xE8698A)
        case .night: Self.color(0x5E88D6)
        }
    }

    /// The lifter against the plate: dark, with the worked muscles bright.
    var lifter: LifterInks {
        switch self {
        case .day: LifterInks(body: 0x22485A, kit: 0x0F2733, muscle: 0x1E86FF)
        case .dusk: LifterInks(body: 0x3A2566, kit: 0x160E36, muscle: 0x3D9BFF)
        case .night: LifterInks(body: 0x1C3468, kit: 0x0A1536, muscle: 0x3D9BFF)
        }
    }

    /// The thin gaps between the lifter's parts.
    var line: Color {
        switch self {
        case .day: Self.color(0x0C222D)
        case .dusk: Self.color(0x160E36)
        case .night: Self.color(0x081029)
        }
    }

    /// The light the plate leaves along an edge.
    var rim: Color {
        switch self {
        case .day: Self.color(0xFFF6D8)
        case .dusk: Self.color(0xFFE0A6)
        case .night: Self.color(0xF0F4FF)
        }
    }

    /// What anything standing in the light casts on the ground.
    var shadow: Color {
        switch self {
        case .day: Self.color(0x0B2B33)
        case .dusk: Self.color(0x0D0826)
        case .night: Self.color(0x040917)
        }
    }

    /// Words on the sky.
    public var ink: Color {
        switch self {
        case .day: Self.color(0x0B2B3A)
        case .dusk, .night: .white
        }
    }

    static func color(_ hex: Int) -> Color { Palette.dynamic(dark: (hex, 1), light: (hex, 1)) }
}

/// The three inks of the plate in the sky.
struct PlateInks {
    let rim: Color
    let face: Color
    let hub: Color
}

/// One piece of land: the side the plate lights, and the other.
struct LitInks {
    let lit: Color
    let shade: Color
}
