import DesignSystem
import SwiftUI

/// A way into another screen, as a picture of what is there with its name
/// over the sky. Two stand side by side. At the largest text sizes the
/// picture goes and it reads as a plain row.
struct PictureLink<Route: Hashable, Picture: View>: View {
    let title: LocalizedStringKey
    let detail: String?
    let route: Route
    /// Drawn in the light it is given, clear of its top leading corner.
    @ViewBuilder let picture: (TrailLight) -> Picture

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let light = TrailLight(at: .now)
        NavigationLink(value: route) {
            if typeSize.isAccessibilitySize {
                HStack(spacing: Space.s3) {
                    words
                    Spacer(minLength: Space.s2)
                    Chevron()
                }
                .foregroundStyle(Palette.ink)
                .padding(Space.s4)
                .cardSurface()
            } else {
                picture(light)
                    .frame(height: 148)
                    .overlay(alignment: .topLeading) {
                        words.foregroundStyle(light.ink).padding(Space.s3)
                    }
                    .clipShape(.rect(cornerRadius: Radius.xl))
                    .contentShape(.rect(cornerRadius: Radius.xl))
            }
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }

    private var words: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.topsetHeadline)
            if let detail { Text(verbatim: detail).font(.topsetFootnote).maxLines(1) }
        }
        .multilineTextAlignment(.leading)
    }
}
