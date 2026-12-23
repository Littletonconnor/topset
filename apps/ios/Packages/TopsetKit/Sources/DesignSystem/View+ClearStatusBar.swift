import SwiftUI

extension View {
    /// For a picture that fills the screen: iOS writes the time and the
    /// battery in the app's light or dark ink, which a night sky in light mode, or
    /// a day sky in dark mode, would swallow. A little of the app's own
    /// background at the top keeps them readable.
    public func clearStatusBar(on light: TrailLight) -> some View {
        modifier(ClearStatusBar(light: light))
    }
}

private struct ClearStatusBar: ViewModifier {
    let light: TrailLight

    @Environment(\.colorScheme) private var scheme

    func body(content: Content) -> some View {
        content.overlay(alignment: .top) {
            if (scheme == .dark) == (light == .day) {
                LinearGradient(
                    colors: [Palette.bg.opacity(0.6), Palette.bg.opacity(0.5), Palette.bg.opacity(0)],
                    startPoint: .top, endPoint: .bottom
                )
                .frame(height: 72)
                .allowsHitTesting(false)
            }
        }
    }
}
