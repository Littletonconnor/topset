import DesignSystem
import SwiftUI

/// Home's invite card before the first friend: you on the trail with a place open, what friends add, one
/// tinted button, since Today's one solid blue is Start, and ✕, which hides it for good. You › Friends stays for later.
struct FriendsInviteCard: View {
    let onInvite: () -> Void
    let onClose: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ComingAlong(faceSize: 40).frame(height: 130)
            words.padding(Space.s4)
        }
        .cardSurface()
        .clipShape(.rect(cornerRadius: Radius.xl))
    }

    private var words: some View {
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
                "Fill your bars side by side, see how far each of you walks and runs, and race for the week."
            )
            .font(.topsetFootnote)
            .foregroundStyle(Palette.ink2)
            CardButton("Invite a friend", .tinted, systemImage: "person.badge.plus", action: onInvite)
        }
    }
}
