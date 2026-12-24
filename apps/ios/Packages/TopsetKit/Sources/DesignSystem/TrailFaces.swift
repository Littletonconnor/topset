import SwiftUI

/// Everyone's face on the trail, in pins whose points touch the path. They
/// come furthest first, so nearer faces stand in front. The lifter's own has
/// a blue ring.
struct TrailFaces<Face: View>: View {
    let walkers: [TrailWalker]
    let crowd: TrailCrowd
    let me: String?
    let light: TrailLight
    @ViewBuilder let face: (TrailWalker, CGFloat) -> Face

    var body: some View {
        ForEach(crowd.pins) { pin in
            PinBody(outline: pin.outline, light: light)
                .position(pin.outline.frame.center)
                .zIndex(Double(pin.order) * 2)
        }
        ForEach(walkers) { walker in
            if let spot = crowd.spots[walker.id] {
                face(walker, spot.face)
                    .pinRing(mine: walker.id == me)
                    // Faces in a pin that is too narrow for them still end in a white edge.
                    .background { Circle().inset(by: -PinOutline.ring + 1).fill(.white) }
                    .fixedSize()
                    .position(spot.center)
                    .zIndex(Double(spot.order) * 2 + (walker.id == me ? 1.5 : 1))
            }
        }
    }
}
