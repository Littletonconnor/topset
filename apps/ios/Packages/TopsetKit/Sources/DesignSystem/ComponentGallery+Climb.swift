import SwiftUI

/// A week's challenge as a climb: on a card, before anyone has started, and over a whole screen.
extension ComponentGallery {
    @MainActor static var mountainClimbs: some View {
        VStack(spacing: Space.s3) {
            climb([0.3, 0.62], light: .day, place: .card).frame(height: 150)
            climb([0, 0], light: .night, place: .card).frame(height: 150)
            climb([0.2, 0.55, 0.3, 0.74], light: .dusk, place: .screen(covered: 180, words: 90)).frame(height: 700)
        }
    }

    @MainActor
    private static func climb(
        _ shares: [Double], light: TrailLight, place: MountainClimb<ClimbFace>.Place
    ) -> some View {
        MountainClimb(
            climbers: shares.enumerated().map { Climber(id: "\($0)", share: $1) }, me: "1", light: light, place: place,
            faceSize: place == .card ? 30 : 50
        ) { climber, size in ClimbFace(climber: climber, size: size) }
    }
}

private struct ClimbFace: View {
    let climber: Climber
    let size: CGFloat

    var body: some View {
        let colors = [Palette.plateRed, Palette.plateBlue, Palette.plateGreen, Palette.plateYellow]
        Circle().fill(colors[(Int(climber.id) ?? 0) % colors.count]).frame(width: size, height: size)
    }
}
