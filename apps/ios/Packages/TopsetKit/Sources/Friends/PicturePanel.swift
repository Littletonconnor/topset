import DesignSystem
import SwiftUI

/// The one card at the foot of a picture that fills the screen, such as the
/// trail or a challenge. With a workout or cardio under way, its bar floats
/// under the card: the card then stands clear of it and lines up with its sides.
struct PicturePanel<Panel: View>: ViewModifier {
    /// How much of the bottom of the screen the card and the bar cover.
    @Binding var covered: CGFloat
    @ViewBuilder let panel: () -> Panel

    @Environment(\.liveBarShown) private var liveBarShown
    @State private var height: CGFloat = 0
    /// The home indicator, and the bar while it is there.
    @State private var inset: CGFloat = 0

    func body(content: Content) -> some View {
        let place = PanelPlace(aboveBar: liveBarShown)
        content
            .overlay(alignment: .bottom) {
                panel()
                    .onGeometryChange(for: CGFloat.self) {
                        $0.size.height
                    } action: {
                        height = $0
                    }
                    .padding(.horizontal, place.side)
                    .padding(.bottom, place.gap)
            }
            .onGeometryChange(for: CGFloat.self) {
                $0.safeAreaInsets.bottom
            } action: {
                inset = $0
            }
            .onChange(of: place.covered(height: height, inset: inset), initial: true) { _, now in
                if height > 0 { covered = now }
            }
    }
}

/// Where that card sits, with and without the bar under it.
struct PanelPlace: Equatable {
    /// From each side of the screen.
    let side: CGFloat
    /// Between the card and what is under it.
    let gap: CGFloat

    init(aboveBar: Bool) {
        // iOS insets the bar 28 pt from the sides while the tab bar is hidden.
        side = aboveBar ? Space.s6 + Space.s1 : Space.s3
        gap = aboveBar ? Space.s2 : 0
    }

    /// How much of the bottom of the screen is taken, for a card this tall.
    func covered(height: CGFloat, inset: CGFloat) -> CGFloat { height + gap + max(inset, Space.s6) }
}

extension View {
    func picturePanel(covered: Binding<CGFloat>, @ViewBuilder panel: @escaping () -> some View) -> some View {
        modifier(PicturePanel(covered: covered, panel: panel))
    }
}
