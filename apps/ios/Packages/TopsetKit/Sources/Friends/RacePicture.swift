import DesignSystem
import SwiftUI

/// Two people's challenge in one picture: both on a mountain, two lines from
/// the same start, or both on the trail. Until someone gains on a lift there are
/// no lines to tell apart, so it shows that lift with both faces under it.
struct RacePicture: View {
    let kind: Race.Kind
    let sides: [Race.Side]
    /// The lift a challenge on one lift is on.
    var exerciseID: String?
    var faceSize: CGFloat = 40

    var body: some View {
        switch kind {
        case .workouts:
            MountainClimb(
                climbers: sides.map { Climber(id: $0.id, share: $0.share) }, me: me, light: TrailLight(at: .now),
                faceSize: faceSize
            ) { climber, size in face(climber.id, size: size) }
        case .lift:
            if sides.contains(where: \.hasGained) {
                GainLines(lines: sides.map(\.line), faceSize: faceSize) { line in face(line.id, size: faceSize) }
            } else {
                LiftScene(exerciseID ?? "barbell-bench-press", light: TrailLight(at: .now), across: 0.76)
                    .overlay(alignment: .bottomLeading) { faces.padding(Space.s4) }
            }
        case .distance, .minutes:
            TrailStrip(
                walkers: sides.map { TrailWalker(id: $0.id, metres: $0.along(kind)) }, me: me,
                light: TrailLight(at: .now),
                faceSize: faceSize
            ) { walker in face(walker.id, size: faceSize) }
        }
    }

    private var faces: some View {
        HStack(spacing: Space.s2) {
            ForEach(sides) { RaceFace(side: $0, size: faceSize) }
        }
    }

    private var me: String? { sides.first(where: \.me)?.id }

    @ViewBuilder
    private func face(_ id: String, size: CGFloat) -> some View {
        if let side = sides.first(where: { $0.id == id }) { RaceFace(side: side, size: size) }
    }
}

extension Race.Side {
    var line: GainLine { GainLine(id: id, color: color, points: gains) }
}

/// One of the two in a challenge, ringed in their colour.
struct RaceFace: View {
    let side: Race.Side
    var size: CGFloat = 40

    var body: some View { FriendFace(id: side.id, name: side.name, me: side.me, size: size, color: side.color) }
}
