import Contracts
import DesignSystem
import SwiftUI

/// A challenge from before races, in the list: who it is with, whether they
/// have answered, and how it is going. It opens its page.
struct OlderChallengeRow: View {
    let challenge: ChallengeRecord
    let colors: [String: PlateColor]
    let today: String

    var body: some View {
        HStack(spacing: Space.s3) {
            if let other = challenge.members.first(where: { !$0.me }) {
                FriendFace(id: other.athleteID, name: other.displayName, color: colors[other.athleteID])
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: ChallengeRowText.title(challenge)).font(.topsetHeadline).foregroundStyle(Palette.ink)
                Text(verbatim: ChallengeRowText.detail(challenge, today: today))
                    .font(.topsetFootnote)
                    .monospacedDigit()
                    .foregroundStyle(Palette.ink2)
            }
            .maxLines(2)
            Spacer(minLength: Space.s2)
            Chevron()
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s2)
        .frame(minHeight: 60)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}

/// Its page, pushed from its row.
struct OlderChallengeRoute: Hashable {
    let challengeID: String
}
