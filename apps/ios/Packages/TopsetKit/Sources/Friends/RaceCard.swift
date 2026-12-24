import DesignSystem
import SwiftUI

/// A challenge on Friends and on Today: its picture with the two of you in it, who is
/// winning and how long is left. It opens the challenge.
struct RaceCard: View {
    let race: Race
    let today: String
    /// Today has a page to share, so its picture is a strip whatever the kind.
    var compact = false

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        NavigationLink(value: RaceRoute(raceID: race.id)) {
            VStack(spacing: 0) {
                if !typeSize.isAccessibilitySize {
                    RacePicture(
                        kind: race.kind, sides: race.sides, exerciseID: race.exerciseID, faceSize: compact ? 26 : 30
                    )
                    .frame(height: compact ? 104 : Self.height(race.kind))
                }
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
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .cardSurface()
        .clipShape(.rect(cornerRadius: Radius.xl))
        .accessibilityElement(children: .combine)
    }

    /// The trail is a strip; a mountain and a pair of lines need height to read.
    static func height(_ kind: Race.Kind) -> CGFloat { Race.Kind.cardio.contains(kind) ? 112 : 150 }
}

/// A challenge's page, pushed from its card.
struct RaceRoute: Hashable {
    let raceID: String
}
