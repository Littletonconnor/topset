import Contracts
import DesignSystem
import Store
import SwiftUI

/// Who cheered your newest workout, on Friends: their faces with you on that
/// lift. No words from them, only the cheer.
struct CheersCard: View {
    let cheers: CheersText
    let colors: [String: PlateColor]

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        Group {
            if typeSize.isAccessibilitySize {
                words(Palette.ink, ring: Palette.surface1)
            } else {
                let light = TrailLight(at: .now)
                LiftScene(FriendScene.exerciseID(cheers.mine), light: light, across: 0.78)
                    .frame(height: 132)
                    .overlay(alignment: .topLeading) { words(light.ink, ring: light.ink).padding(.trailing, 124) }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardSurface()
        .clipShape(.rect(cornerRadius: Radius.xl))
        .accessibilityElement(children: .combine)
    }

    private func words(_ ink: Color, ring: Color) -> some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            Text(verbatim: cheers.line).font(.topsetTitle3).foregroundStyle(ink)
            FaceStack(people: cheers.faces, size: 36, ring: ring, colors: colors)
        }
        .padding(Space.s4)
    }
}
