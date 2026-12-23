import SwiftUI

/// Everyone's face on the trail, each with a point under it that touches the
/// path. The furthest is drawn first, so nearer faces stand in front.
struct TrailFaces<Face: View>: View {
    let walkers: [TrailWalker]
    let crowd: TrailCrowd
    @ViewBuilder let face: (TrailWalker, CGFloat) -> Face

    var body: some View {
        ForEach(walkers.sorted { ($0.metres, $0.id) > ($1.metres, $1.id) }) { walker in
            if let spot = crowd.spots[walker.id] {
                if let tip = spot.tip {
                    TrailPointer().position(x: tip.x, y: tip.y - TrailCrowd.pointer.height / 2)
                }
                face(walker, spot.face)
                    .padding(TrailCrowd.ring)
                    .background(.white, in: .circle)
                    .shadow(color: .black.opacity(0.2), radius: 3, y: 1)
                    .fixedSize()
                    .position(spot.center)
            }
        }
    }
}
