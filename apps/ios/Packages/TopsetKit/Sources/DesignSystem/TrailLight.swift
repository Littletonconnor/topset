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

    /// The sky from the top down.
    var sky: [Color] {
        switch self {
        case .day: [Self.color(0xBFE1FA), Self.color(0xEAF6FD)]
        case .dusk: [Self.color(0x27376B), Self.color(0xF2A77B)]
        case .night: [Self.color(0x142A52), Self.color(0x4A5C92)]
        }
    }

    /// The sun, or the moon.
    var sun: Color {
        switch self {
        case .day: Self.color(0xFFE9A8)
        case .dusk: Self.color(0xFFD9A0)
        case .night: Self.color(0xF7C98B)
        }
    }

    /// The far hills, the near hills and the ground the trail is on.
    var hills: [Color] {
        switch self {
        case .day: [Self.color(0xA9D3C9), Self.color(0x79B8A6), Self.color(0x4C9A85)]
        case .dusk: [Self.color(0x7A6A94), Self.color(0x4B5686), Self.color(0x2C3C69)]
        case .night: [Self.color(0x2C4474), Self.color(0x213660), Self.color(0x15264A)]
        }
    }

    /// The valley floor, from the horizon to your feet.
    var ground: [Color] {
        switch self {
        case .day: [Self.color(0xA8D2BF), Self.color(0x3E8C76)]
        case .dusk: [Self.color(0x5A6595), Self.color(0x1C2A50)]
        case .night: [Self.color(0x34487C), Self.color(0x101E3E)]
        }
    }

    /// The foot of a climb, dark enough for white week numbers.
    var climbFoot: Color {
        switch self {
        case .day: Self.color(0x1F6B57)
        case .dusk: Self.color(0x1C2A50)
        case .night: Self.color(0x101E3E)
        }
    }

    /// The trees along the path.
    var trees: Color {
        switch self {
        case .day: Self.color(0x2B7561)
        case .dusk: Self.color(0x1B2748)
        case .night: Self.color(0x0A1530)
        }
    }

    /// Words on the sky.
    public var ink: Color {
        switch self {
        case .day: Self.color(0x0B2B3A)
        case .dusk, .night: .white
        }
    }

    private static func color(_ hex: Int) -> Color { Palette.dynamic(dark: (hex, 1), light: (hex, 1)) }
}
