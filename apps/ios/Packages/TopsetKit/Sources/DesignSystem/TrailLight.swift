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

    /// The sky in soft bands, from the top down. `ink` reads on every one, 4.5:1 or better.
    var sky: [Color] {
        switch self {
        case .day: [0x8FCBEA, 0xA9D8EC, 0xC6E5EC, 0xE4F1E6].map(Self.color)
        case .dusk: [0x3B2A6B, 0x7A3C7E, 0xB84A74, 0xC24F45].map(Self.color)
        case .night: [0x0B1740, 0x12265A, 0x1B3876, 0x2A5096].map(Self.color)
        }
    }

    /// The sun or the moon, as a weight plate.
    var plate: PlateInks {
        switch self {
        case .day: PlateInks(rim: Self.color(0xFFEDB8), face: Self.color(0xF9D377), hub: Self.color(0xE3A03A))
        case .dusk: PlateInks(rim: Self.color(0xFFE0A2), face: Self.color(0xFFBC6E), hub: Self.color(0xEE7850))
        case .night: PlateInks(rim: Self.color(0xF5F8FF), face: Self.color(0xCFDCFB), hub: Self.color(0x8BA6E0))
        }
    }

    /// The mountains at the back, which `ink` reads on too.
    var far: LitInks {
        switch self {
        case .day: LitInks(lit: Self.color(0x8DC2CC), shade: Self.color(0x5E9DB0))
        case .dusk: LitInks(lit: Self.color(0x963E70), shade: Self.color(0x662C6E))
        case .night: LitInks(lit: Self.color(0x4870BA), shade: Self.color(0x284A8C))
        }
    }

    /// The nearer hills, and the rock a path climbs. By day they are too dark for `ink`: words end above them or take
    /// `.onGround(_:)`.
    var near: LitInks {
        switch self {
        case .day: LitInks(lit: Self.color(0x4A9A8E), shade: Self.color(0x1F6468))
        case .dusk: LitInks(lit: Self.color(0x65306E), shade: Self.color(0x3B2160))
        case .night: LitInks(lit: Self.color(0x264A90), shade: Self.color(0x132A5C))
        }
    }

    /// The ground at your feet, dark enough for white words.
    public var ground: Color {
        switch self {
        case .day: Self.color(0x1D5560)
        case .dusk: Self.color(0x281952)
        case .night: Self.color(0x0F1E47)
        }
    }

    /// The light along the top of the ground.
    var edge: Color {
        switch self {
        case .day: Self.color(0x8FD0BA)
        case .dusk: Self.color(0xF0808F)
        case .night: Self.color(0x6E97E2)
        }
    }

    /// The lifter against the plate: dark, with the worked muscles bright.
    var lifter: LifterInks {
        switch self {
        case .day: LifterInks(body: 0x234B5D, kit: 0x142F3C, muscle: 0x1F87FF)
        case .dusk: LifterInks(body: 0x3D276B, kit: 0x1C1242, muscle: 0x3D9BFF)
        case .night: LifterInks(body: 0x203C76, kit: 0x0E1C42, muscle: 0x3D9BFF)
        }
    }

    /// The thin gaps between the lifter's parts.
    var line: Color {
        switch self {
        case .day: Self.color(0x0A212C)
        case .dusk: Self.color(0x140C33)
        case .night: Self.color(0x060D24)
        }
    }

    /// The light the plate leaves along an edge.
    var rim: Color {
        switch self {
        case .day: Self.color(0xFFF8DF)
        case .dusk: Self.color(0xFFE6B8)
        case .night: Self.color(0xFFFFFF)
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

    /// Words on the sky. A view takes it with `.onSky(_:)`, which sets its switches and menus to match.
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
