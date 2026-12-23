import Contracts
import DesignSystem
import SwiftUI

/// The first friend's welcome: their face, that they're in, and the easiest
/// game to start, a week against each other. ✕ puts it away for good.
struct FirstFriendCard: View {
    let friend: FriendRecord
    /// False when something above it already holds the page's solid blue button.
    let leads: Bool
    let onDismiss: () -> Void
    let onChallenge: () -> Void

    private var name: String { FriendsText.firstName(friend.displayName) }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            HStack(alignment: .top, spacing: Space.s3) {
                FriendFace(id: friend.athleteID, name: friend.displayName, size: 40)
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(name)’s in").font(.topsetHeadline).foregroundStyle(Palette.ink)
                    Text("You’ll see each other’s week, new bests and workouts here.")
                        .font(.topsetFootnote)
                        .foregroundStyle(Palette.ink2)
                }
                Spacer(minLength: Space.s2)
                Button("Close", systemImage: "xmark", action: onDismiss)
                    .labelStyle(.iconOnly)
                    .font(.topsetFootnote.weight(.semibold))
                    .foregroundStyle(Palette.ink2)
                    .frame(width: 44, height: 44)
                    .contentShape(.rect)
                    .padding(.top, -Space.s3)
                    .padding(.trailing, -Space.s3)
            }
            CardButton(
                "Challenge \(name) to a duel", leads ? .filled : .tinted, systemImage: "calendar", action: onChallenge)
        }
        .padding(Space.s4)
        .cardSurface()
    }
}
