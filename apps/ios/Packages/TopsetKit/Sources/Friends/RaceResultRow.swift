import Contracts
import DesignSystem
import Store
import SwiftUI

/// A challenge that just ended, on Friends until it is opened: "Your
/// challenge with Jo is over", beside the faces of up to three in it. Who won waits for the page.
struct RaceResultRow: View {
    let result: ChallengeResultRecord
    /// Each person's colour by athlete id, the one they had during it.
    let colors: [String: PlateColor]
    let onOpen: () -> Void

    var body: some View {
        Button(action: onOpen) {
            HStack(spacing: Space.s3) {
                HStack(spacing: -Space.s3) {
                    ForEach(result.members.sorted { $0.me && !$1.me }.prefix(3), id: \.athleteID) { member in
                        FriendFace(
                            id: member.athleteID, name: member.displayName, me: member.me, size: 44,
                            color: colors[member.athleteID] ?? (member.me ? .blue : .red))
                    }
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: ChallengeArrival.title(result)).font(.topsetHeadline).foregroundStyle(Palette.ink)
                    Text("See how it went").font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
                Spacer(minLength: Space.s2)
                Chevron()
            }
            .padding(.horizontal, Space.s4)
            .frame(minHeight: 72)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .cardSurface()
    }
}
