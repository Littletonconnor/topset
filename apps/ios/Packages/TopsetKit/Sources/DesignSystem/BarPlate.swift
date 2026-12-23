import CoreGraphics

/// One plate as the bar's painter draws it, in real millimetres.
struct BarPlate: Equatable {
    /// The radius of a full-size plate, which stands on the floor.
    static let fullSize: CGFloat = 225

    /// Its pictures in `Barbell.xcassets`, without the part: "plate-38".
    let picture: String
    let radius: CGFloat
    let thickness: CGFloat
    let color: PlateColor
    /// Set round the top of its face.
    let letters: String
    var gold = false
    /// A weight is set larger than a name.
    var isWeight = false

    /// The flat ring between the hub and the rim, where the letters go.
    private var ring: ClosedRange<CGFloat> { min(58, radius * 0.52)...radius * 0.8 }
    var letterRadius: CGFloat { isWeight ? (ring.lowerBound + ring.upperBound) / 2 : 122 }
    var letterSize: CGFloat { isWeight ? min(58, (ring.upperBound - ring.lowerBound) * 0.8) : 38 }
}
