import SwiftUI

extension VolumeRangeBars {
    /// Where weekly sets sit against a band, in the words the row shows.
    public enum Status: Hashable, Sendable {
        case inRange
        /// Sets short of the band's floor.
        case under(Double)
        /// Sets past the band's top.
        case over(Double)

        public init(_ sets: Double, range: ClosedRange<Double>) {
            if sets < range.lowerBound {
                self = .under(range.lowerBound - sets)
            } else if sets > range.upperBound {
                self = .over(sets - range.upperBound)
            } else {
                self = .inRange
            }
        }

        /// "In range", "1.5 to go", "2 over".
        public var words: String {
            switch self {
            case .inRange: "In range"
            case .under(let short): "\(VolumeRangeBars.decimalString(short)) to go"
            case .over(let past): "\(VolumeRangeBars.decimalString(past)) over"
            }
        }

        var glyph: String {
            switch self {
            case .inRange: "checkmark"
            case .under: "arrow.up"
            case .over: "arrow.down"
            }
        }

        var color: Color {
            switch self {
            case .inRange: Palette.statusUp
            case .under, .over: Palette.attention
            }
        }
    }
}
