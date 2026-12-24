import DesignSystem
import SwiftUI

/// The valley at dusk behind a challenge's result, with the result's words at the
/// top and the sun under them, so white words are never on it.
struct RaceValley<Face: View>: View {
    var walkers: [TrailWalker] = []
    var me: String?
    /// Points at the bottom under the page's panel.
    var covered: CGFloat = 0
    let title: String
    let detail: String
    @ViewBuilder let face: (TrailWalker, CGFloat) -> Face

    /// Where the land starts and the words end, on the screen.
    @State private var top: CGFloat = 0
    @State private var bottom: CGFloat = 0

    var body: some View {
        ZStack(alignment: .top) {
            TrailValley(
                walkers: walkers, me: me, light: .dusk, covered: covered, words: max(0, bottom - top), face: face
            )
            .onGeometryChange(for: CGFloat.self) {
                $0.frame(in: .global).minY
            } action: {
                top = $0
            }
            .ignoresSafeArea()
            RaceWords(title: title, detail: detail)
                .padding(.bottom, Space.s2)
                .onGeometryChange(for: CGFloat.self) {
                    $0.frame(in: .global).maxY
                } action: {
                    bottom = $0
                }
        }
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
