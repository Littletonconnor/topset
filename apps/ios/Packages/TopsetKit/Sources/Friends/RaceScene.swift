import DesignSystem
import SwiftUI

/// A challenge's picture over a whole screen, with its words at the top, however
/// tall they are, and whatever the picture is about between them and the panel.
struct RaceScene<Words: View>: View {
    let kind: Race.Kind
    let sides: [Race.Side]
    var game = RaceGame()
    /// Whether everyone has set off from the start.
    var ready = true
    let light: TrailLight
    /// How much of the bottom a panel covers.
    var covered: CGFloat = 0
    @ViewBuilder let words: () -> Words

    var body: some View {
        SkyScene(light: light, covered: covered, words: words) { place in
            RacePicture(kind: kind, sides: sides, game: game, ready: ready, place: place, light: light)
        }
    }
}

/// Any picture over a whole screen, told where its words end and the panel starts.
struct SkyScene<Words: View, Picture: View>: View {
    let light: TrailLight
    var covered: CGFloat = 0
    @ViewBuilder let words: () -> Words
    @ViewBuilder let picture: (PicturePlace) -> Picture

    /// Where the sky starts and the words end, on the screen.
    @State private var top: CGFloat = 0
    @State private var bottom: CGFloat = 0

    var body: some View {
        ZStack(alignment: .top) {
            picture(.screen(covered: covered, words: max(0, bottom - top)))
                .onGeometryChange(for: CGFloat.self) {
                    $0.frame(in: .global).minY
                } action: {
                    top = $0
                }
                .clearStatusBar(on: light)
                .ignoresSafeArea()
            words()
                .padding(.bottom, Space.s2)
                .onGeometryChange(for: CGFloat.self) {
                    $0.frame(in: .global).maxY
                } action: {
                    bottom = $0
                }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }
}

/// Who won and by how much, at the top of a result.
struct RaceWords: View {
    let title: String
    let detail: String

    var body: some View {
        VStack(spacing: Space.s1) {
            Text(verbatim: title).font(.topsetLargeTitle)
            Text(verbatim: detail).font(.topsetBody)
        }
        .foregroundStyle(Palette.ink)
        .multilineTextAlignment(.center)
        .padding(.horizontal, Space.s4)
        .accessibilityElement(children: .combine)
    }
}
