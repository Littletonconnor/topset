import SwiftUI

/// A `WaitingItem` as a card on the shelf: what it is over the sky, a picture of it, and its answer on the ground.
/// Tapping anywhere on the card does what the button does, unless there is more to open; a yes or no question
/// waits for one of its two buttons. ✕ takes any of them away unanswered. It grows with its words, and at the accessibility text sizes the picture
/// stands above them.
struct WaitingCard: View {
    let item: WaitingItem
    let light: TrailLight
    let onHide: () -> Void

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        if let onSeen = item.onSeen {
            card.onGeometryChange(for: Bool.self) {
                Self.isWhole(
                    $0.size, across: $0.bounds(of: .scrollView(axis: .horizontal)),
                    down: $0.bounds(of: .scrollView(axis: .vertical)))
            } action: {
                if $0 { onSeen() }
            }
        } else {
            card
        }
    }

    /// Whether all of a card is in sight. It must be inside the shelf and the page: a card on the shelf's first page
    /// may still be under the edge of the screen.
    /// - Parameters:
    ///   - across: what the shelf shows, measured from the card.
    ///   - down: what the page shows, measured from the card.
    nonisolated static func isWhole(_ size: CGSize, across: CGRect?, down: CGRect?) -> Bool {
        guard let across, let down, size.width > 0, size.height > 0 else { return false }
        let wide = min(size.width, across.maxX) - max(0, across.minX)
        let tall = min(size.height, down.maxY) - max(0, down.minY)
        return wide >= size.width * 0.95 && tall >= size.height * 0.95
    }

    private var card: some View {
        content
            .cardSurface()
            .clipShape(.rect(cornerRadius: Radius.xl))
            .contentShape(.rect(cornerRadius: Radius.xl))
            .onTapGesture(perform: tap)
            .accessibilityElement(children: item.decline == nil ? .combine : .contain)
            .accessibilityActions {
                if let more = item.more { Button("All choices", action: more) }
            }
            .overlay(alignment: .topTrailing) { HideCardButton(title: item.title, action: onHide) }
    }

    private func tap() {
        if let more = item.more { return more() }
        if item.decline == nil { item.open() }
    }

    @ViewBuilder private var content: some View {
        if typeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 0) {
                WaitingScene(picture: item.picture, light: light).frame(height: WaitingScene.height)
                VStack(alignment: .leading, spacing: Space.s4) {
                    VStack(alignment: .leading, spacing: Space.s1) {
                        title.foregroundStyle(Palette.ink)
                        detail.foregroundStyle(Palette.ink2)
                    }
                    ButtonPair {
                        if let decline = item.decline {
                            CardButton(verbatim: decline.title, .gray, action: decline.action)
                        }
                        CardButton(verbatim: item.button, .tinted, action: item.open)
                    }
                }
                .padding(Space.s4)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            }
        } else {
            VStack(alignment: .leading, spacing: 0) {
                title.onSky(light).padding(.trailing, HideCardButton.room)
                VStack(alignment: .leading, spacing: Space.s2) {
                    detail.onSky(light).padding(.top, 2).padding(.trailing, WaitingScene.aside)
                    Spacer(minLength: 0)
                    buttons
                }
                .frame(minHeight: WaitingScene.foot, maxHeight: .infinity, alignment: .topLeading)
            }
            .padding([.top, .horizontal], Space.s4)
            .frame(maxWidth: .infinity, minHeight: WaitingScene.height, maxHeight: .infinity, alignment: .topLeading)
            .background { WaitingScene(picture: item.picture, light: light) }
        }
    }

    private var title: some View {
        Text(verbatim: item.title).font(.topsetTitle3.weight(.bold)).fixedSize(horizontal: false, vertical: true)
    }

    private var detail: some View {
        HStack(spacing: 6) {
            if let client = item.client { AIMark(client: client, size: 18).accessibilityHidden(true) }
            if !item.detail.isEmpty {
                Text(verbatim: item.detail).font(.topsetFootnote.weight(.medium))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    /// Yes first: it is the one the card is about.
    private var buttons: some View {
        HStack(spacing: Space.s2) {
            Button(item.button, action: item.open).buttonStyle(.pillOnPicture)
            if let decline = item.decline {
                Button(decline.title, action: decline.action).buttonStyle(.quietPillOnPicture)
            }
        }
        // The pills take taps 4 points past what they draw.
        .padding(.bottom, Space.s4 - (HitTarget.min - 36) / 2)
    }
}

#Preview {
    ScrollView { ComponentGallery.waitingCards.padding() }
        .background(Palette.bg)
}
