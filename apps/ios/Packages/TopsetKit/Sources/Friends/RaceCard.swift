import DesignSystem
import SwiftUI

/// A challenge on Friends and on Today: its picture with everyone in it, who is
/// winning and how long is left, in the sky. It opens the challenge.
struct RaceCard: View {
    let race: Race
    let today: String

    var body: some View {
        NavigationLink(value: RaceRoute(raceID: race.id)) {
            PictureCardWords(
                title: RaceText.title(race, today: today), detail: RaceText.detail(race, today: today),
                picture: Self.pictureUnderWords(race.kind)
            ) { place, light in
                RacePicture(
                    kind: race.kind, sides: race.sides, game: race.game, place: place, light: light, faceSize: 30)
            }
        }
        .buttonStyle(.plain)
        .cardSurface()
        .clipShape(.rect(cornerRadius: Radius.xl))
        .accessibilityElement(children: .combine)
    }

    /// A past challenge's picture: the trail is a strip; the others need height to read.
    static func height(_ kind: Race.Kind) -> CGFloat { isTrail(kind) ? 112 : 150 }

    /// The same for the part of a card below its words.
    static func pictureUnderWords(_ kind: Race.Kind) -> CGFloat { isTrail(kind) ? 104 : 120 }

    private static func isTrail(_ kind: Race.Kind) -> Bool {
        kind == .distance || kind == .relay || kind == .firstMiles
    }
}

/// A challenge card's two lines in the sky over its picture, or alone beside an arrow in the largest text.
struct PictureCardWords<Picture: View>: View {
    let title: String
    let detail: String
    /// How tall the part of the card below its words is.
    let picture: CGFloat
    @ViewBuilder let scene: (PicturePlace, TrailLight) -> Picture

    @Environment(\.dynamicTypeSize) private var typeSize

    init(
        title: String, detail: String, picture: CGFloat,
        @ViewBuilder scene: @escaping (PicturePlace, TrailLight) -> Picture
    ) {
        self.title = title
        self.detail = detail
        self.picture = picture
        self.scene = scene
    }

    var body: some View {
        Group {
            if typeSize.isAccessibilitySize { wordsAlone } else { wordsInTheSky }
        }
        .contentShape(.rect)
    }

    /// The card grows with its words, so they never reach anyone's face.
    private var wordsInTheSky: some View {
        // Read as the card draws, so the words' ink is the ink of the sky behind them.
        let light = TrailLight(at: .now)
        return HStack(alignment: .top, spacing: Space.s3) {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: title).font(.topsetTitle3)
                DottedText(verbatim: detail).font(.topsetFootnote)
            }
            .maxLines(2)
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
            .onSky(light)
            .frame(maxWidth: .infinity, alignment: .leading)
            Chevron(on: light).padding(.top, Space.s1)
        }
        .padding([.horizontal, .top], Space.s4)
        .padding(.bottom, picture)
        // On a shelf every card is as tall as the tallest: its sky grows, and the picture stays at the foot.
        .frame(maxHeight: .infinity, alignment: .top)
        .background { scene(.underWords(height: picture), light) }
    }

    /// The largest text sizes need the whole card.
    private var wordsAlone: some View {
        HStack(spacing: Space.s3) {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: title).font(.topsetHeadline).foregroundStyle(Palette.ink)
                DottedText(verbatim: detail).font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
            .maxLines(2)
            Spacer(minLength: Space.s2)
            Chevron()
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s3)
        .frame(minHeight: 64, maxHeight: .infinity)
    }
}

/// A challenge's page, pushed from its card.
struct RaceRoute: Hashable {
    let raceID: String
}
