import DesignSystem
import SwiftUI

/// Home's invite card before the first friend: what friends add, one
/// tinted button, since Today's one solid blue is Start, and ✕, which hides it for good. You › Friends stays for later.
struct FriendsInviteCard: View {
    let onInvite: () -> Void
    let onClose: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            HStack(alignment: .top, spacing: Space.s3) {
                Label("Train with friends", systemImage: "person.2")
                    .font(.topsetHeadline)
                    .foregroundStyle(Palette.ink)
                Spacer(minLength: Space.s2)
                Button("Close", systemImage: "xmark", action: onClose)
                    .labelStyle(.iconOnly)
                    .font(.topsetFootnote.weight(.semibold))
                    .foregroundStyle(Palette.ink2)
                    .frame(width: 44, height: 44)
                    .contentShape(.rect)
                    .padding(.top, -Space.s3)
                    .padding(.trailing, -Space.s3)
            }
            Text(
                "See each other’s week, cheer new bests and start a challenge: a duel with one friend or a group goal."
            )
            .font(.topsetFootnote)
            .foregroundStyle(Palette.ink2)
            CardButton("Invite a friend", .tinted, systemImage: "person.badge.plus", action: onInvite)
        }
        .padding(Space.s4)
        .cardSurface()
    }
}
