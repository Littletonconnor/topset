import DesignSystem
import SwiftUI

/// A challenge on Friends and on Today: its picture with everyone in it, who is
/// winning and how long is left, in the sky. It opens the challenge.
struct RaceCard: View {
    let race: Race
    let today: String

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        NavigationLink(value: RaceRoute(raceID: race.id)) {
            Group {
                if typeSize.isAccessibilitySize { wordsAlone } else { wordsInTheSky }
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .cardSurface()
        .clipShape(.rect(cornerRadius: Radius.xl))
        .accessibilityElement(children: .combine)
    }

    /// The card grows with its words, so they never reach anyone's face.
    private var wordsInTheSky: some View {
        // Read as the card draws, so the words' ink is the ink of the sky behind them.
        let light = TrailLight(at: .now)
        let picture = Self.pictureUnderWords(race.kind)
        return HStack(alignment: .top, spacing: Space.s3) {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: RaceText.title(race, today: today)).font(.topsetTitle3)
                Text(verbatim: RaceText.detail(race, today: today)).font(.topsetFootnote)
            }
            .maxLines(2)
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
            .trailInk(light)
            .frame(maxWidth: .infinity, alignment: .leading)
            Chevron(on: light).padding(.top, Space.s1)
        }
        .padding([.horizontal, .top], Space.s4)
        .padding(.bottom, picture)
        .background {
            RacePicture(
                kind: race.kind, sides: race.sides, game: race.game, place: .underWords(height: picture), light: light,
                faceSize: 30)
        }
    }

    /// The largest text sizes need the whole card.
    private var wordsAlone: some View {
        HStack(spacing: Space.s3) {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: RaceText.title(race, today: today))
                    .font(.topsetHeadline)
                    .foregroundStyle(Palette.ink)
                Text(verbatim: RaceText.detail(race, today: today))
                    .font(.topsetFootnote)
                    .foregroundStyle(Palette.ink2)
            }
            .maxLines(2)
            Spacer(minLength: Space.s2)
            Chevron()
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s3)
        .frame(minHeight: 64)
    }

    /// A past challenge's picture: the trail is a strip; the others need height to read.
    static func height(_ kind: Race.Kind) -> CGFloat { isTrail(kind) ? 112 : 150 }

    /// The same for the part of a card below its words.
    private static func pictureUnderWords(_ kind: Race.Kind) -> CGFloat { isTrail(kind) ? 104 : 120 }

    private static func isTrail(_ kind: Race.Kind) -> Bool {
        kind == .distance || kind == .relay || kind == .firstMiles
    }
}

/// A challenge's page, pushed from its card.
struct RaceRoute: Hashable {
    let raceID: String
}
