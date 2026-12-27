import SwiftUI

/// One thing to set up, on a card of its own: what it is over the sky, and a
/// picture of it under the words. The whole card opens it and ✕ hides it. It
/// grows with its words, so they never run into the picture; at the largest
/// text sizes the picture stands above them.
public struct SetupCard<Picture: View>: View {
    private let title: String
    private let detail: String
    private let ink: Color
    private let onOpen: () -> Void
    private let onHide: () -> Void
    private let picture: Picture

    @Environment(\.dynamicTypeSize) private var typeSize

    /// - Parameter picture: fills the card, what it shows at the foot; see `SetupScene`.
    public init(
        _ title: String, detail: String, light: TrailLight, onOpen: @escaping () -> Void,
        onHide: @escaping () -> Void, @ViewBuilder picture: () -> Picture
    ) {
        self.title = title
        self.detail = detail
        ink = light.ink
        self.onOpen = onOpen
        self.onHide = onHide
        self.picture = picture()
    }

    public var body: some View {
        Button(action: onOpen) {
            card.cardSurface().clipShape(.rect(cornerRadius: Radius.xl)).contentShape(.rect(cornerRadius: Radius.xl))
        }
        .buttonStyle(.plain)
        .overlay(alignment: .topTrailing) { hide }
    }

    @ViewBuilder private var card: some View {
        if typeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 0) {
                picture.frame(height: SetupScene.height).clipped()
                words(title: Palette.ink, detail: Palette.ink2)
                    .padding(Space.s4)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            }
        } else {
            words(title: ink, detail: ink)
                .padding([.top, .horizontal], Space.s4)
                .padding(.bottom, SetupScene.foot)
                .frame(
                    maxWidth: .infinity, minHeight: SetupScene.height, maxHeight: .infinity, alignment: .topLeading
                )
                .background { picture }
        }
    }

    private func words(title titleInk: Color, detail detailInk: Color) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(verbatim: title).font(.topsetTitle3.weight(.bold)).foregroundStyle(titleInk)
                // Clear of ✕, which stands above the words once the picture does.
                .padding(.trailing, typeSize.isAccessibilitySize ? 0 : HitTarget.min - Space.s2)
            Text(verbatim: detail).font(.topsetFootnote.weight(.medium)).foregroundStyle(detailInk)
        }
        .multilineTextAlignment(.leading)
        .fixedSize(horizontal: false, vertical: true)
    }

    private var hide: some View {
        Button(action: onHide) {
            Image(systemName: "xmark")
                .font(.system(size: 12, weight: .bold))
                .inFixedShape()
                .foregroundStyle(TrailLight.day.ink)
                .frame(width: 30, height: 30)
                .background(.white.opacity(0.62), in: .circle)
                .frame(width: HitTarget.min, height: HitTarget.min)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .padding(Space.s1)
        .accessibilityLabel(Text("Hide \(title)"))
    }
}

#Preview {
    ScrollView { ComponentGallery.setupCards.padding() }
        .background(Palette.bg)
}
