import SwiftUI

/// One person's colour in Friends: their plates on the bar and the ring on
/// their photo. A real bumper set's colours first, so the bar looks like one.
public enum PlateColor: Int, CaseIterable, Sendable {
    case blue, red, yellow, green, white, black, purple, teal

    /// The colour of the person in this place: the reader is 0 and always blue.
    /// Past the last colour they come round again, skipping the reader's blue.
    public init(place: Int) {
        let others = Self.allCases.count - 1
        self = place <= 0 ? .blue : Self(rawValue: (place - 1) % others + 1) ?? .red
    }

    public var fill: Color {
        switch self {
        case .blue: Palette.plateBlue
        case .red: Palette.plateRed
        case .yellow: Palette.plateYellow
        case .green: Palette.plateGreen
        case .white: Palette.plateWhite
        case .black: Palette.plateBlack
        case .purple: Palette.platePurple
        case .teal: Palette.plateTeal
        }
    }

    /// A line or a dot on a card: white and black plates would be lost on one, so they draw in ink.
    public var line: Color {
        switch self {
        case .white, .black: Palette.ink
        case .blue, .red, .yellow, .green, .purple, .teal: fill
        }
    }

    /// A name or an initial on `fill`.
    public var ink: Color {
        switch self {
        case .yellow, .white: Palette.onPlateLight
        case .blue, .red, .green, .black, .purple, .teal: Palette.onPlate
        }
    }
}
