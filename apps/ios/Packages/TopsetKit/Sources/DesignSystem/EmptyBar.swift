import SwiftUI

/// A bar on its rack with nothing on it yet, in front of the plate in the sky. It says nothing to VoiceOver: the words
/// over it do.
struct EmptyBar: View {
    let light: TrailLight

    static let height: CGFloat = 172
    /// The rack's feet, on the ground.
    static let foot: CGFloat = 12

    var body: some View {
        Canvas { context, size in
            let shape = RaisedBarShape(empty: size)
            let painter = RaisedBarPainter(shape: shape, light: light)
            let ink = RackInks(light)
            for side in [CGFloat(-1), 1] { painter.upright(at: shape.middle + side * shape.half, ink, in: context) }
            painter.bar(
                nil, whip: 0, in: CGSize(width: size.width, height: RaisedBarShape.emptyBar(shape) * 2), context)
        }
        .accessibilityHidden(true)
    }
}

extension RaisedBarShape {
    /// The rack alone, as wide as the page, for one bar.
    init(empty size: CGSize) {
        room = PictureRoom(size, place: .card)
        count = 1
        middle = size.width / 2
        // The bar's ends stay on the page, and a wide display gets no giant's bar.
        unit = min(size.width / 330, 1.3)
        half = 82 * unit
        reach = 150 * unit
        crown = 6
        floor = size.height - EmptyBar.foot
        start = floor - 12 * unit
        step = 26 * unit
        most = max(1, Int((start - crown - 8 * unit) / step))
        faceSize = 0
        sun = .zero
    }

    /// How far down the bar rests: near the top of the rack, at a lifter's shoulders.
    static func emptyBar(_ shape: RaisedBarShape) -> CGFloat { shape.crown + 34 * shape.unit }
}

#Preview {
    VStack(spacing: Space.s4) {
        ForEach([TrailLight.day, .night], id: \.self) { light in
            SkyHeader(.emptyBar, place: SkyPlace(top: 60, margin: 0, width: 402), light: light) {
                SkyWords(title: "What’s first?")
            } ground: {
            }
        }
    }
    .frame(width: 402)
}
