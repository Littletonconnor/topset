import DesignSystem
import SwiftUI

/// Two people's race in one picture: a bar each, or both on the trail.
struct RacePicture: View {
    let kind: Race.Kind
    let sides: [Race.Side]
    var faceSize: CGFloat = 40

    var body: some View {
        switch kind {
        case .workouts:
            HStack(spacing: 0) {
                ForEach(sides) { side in
                    LoadedBar(plates: side.plates, planned: side.planned, leading: 12)
                }
            }
        case .distance:
            TrailStrip(
                walkers: sides.map { TrailWalker(id: $0.id, metres: $0.metres) },
                me: sides.first(where: \.me)?.id, light: TrailLight(at: .now),
                faceSize: faceSize
            ) { walker in
                if let side = sides.first(where: { $0.id == walker.id }) { RaceFace(side: side, size: faceSize) }
            }
        }
    }
}

/// One of the two in a race, ringed in their colour.
struct RaceFace: View {
    let side: Race.Side
    var size: CGFloat = 40

    var body: some View { FriendFace(id: side.id, name: side.name, me: side.me, size: size, color: side.color) }
}
