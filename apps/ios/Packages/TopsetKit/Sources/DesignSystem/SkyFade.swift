import SwiftUI

/// The sky of the landscape fading into the page, behind a picture that has
/// a whole screen: morning in light mode, night in dark.
public struct SkyFade: View {
    @Environment(\.colorScheme) private var scheme

    public init() {}

    public var body: some View {
        let light: TrailLight = scheme == .dark ? .night : .day
        LinearGradient(colors: [light.sky[0], Palette.bg], startPoint: .top, endPoint: .bottom)
            .accessibilityHidden(true)
    }
}
