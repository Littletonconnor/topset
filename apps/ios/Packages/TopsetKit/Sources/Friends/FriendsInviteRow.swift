import DesignSystem
import SwiftUI

/// Friends on Today before the first friend: one quiet row that opens the
/// lifter's invite link, and ✕, which hides it for good. You › Friends stays for later.
struct FriendsInviteRow: View {
    let onInvite: () -> Void
    let onClose: () -> Void

    var body: some View {
        HStack(spacing: 0) {
            Button(action: onInvite) {
                HStack(spacing: Space.s3) {
                    RowIcon("person.2").frame(width: 40)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Train with a friend").font(.topsetHeadline).foregroundStyle(Palette.ink)
                        Text("Compete on workouts, a lift or miles").font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: Space.s2)
                }
                .padding(.leading, Space.s4)
                .padding(.vertical, Space.s3)
                .contentShape(.rect)
                .accessibilityElement(children: .combine)
            }
            .buttonStyle(.plain)
            Button("Hide", systemImage: "xmark", action: onClose)
                .labelStyle(.iconOnly)
                .font(.topsetFootnote.weight(.semibold))
                .foregroundStyle(Palette.ink2)
                .frame(width: HitTarget.min, height: HitTarget.min)
                .contentShape(.rect)
                .padding(.trailing, Space.s1)
        }
        .cardSurface()
    }
}
