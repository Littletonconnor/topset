import DesignSystem
import SwiftUI

/// A person on the Friends screens: their initial on a grey circle, or the
/// reader's own photo once they set one. Names are the only thing a friend
/// shows of themselves, so there are no friend photos to load.
struct FriendFace: View {
    let name: String
    var me = false
    var size: CGFloat = 40

    var body: some View {
        if me {
            ProfileAvatar(size: size) { initial }
        } else {
            initial
        }
    }

    private var initial: some View {
        Text(verbatim: FriendsText.initial(name))
            .font(size < 32 ? .topsetLabel : .topsetHeadline)
            .dynamicTypeSize(...DynamicTypeSize.xLarge)
            .foregroundStyle(Palette.ink)
            .frame(width: size, height: size)
            .background(Palette.fillControlStrong, in: .circle)
            .accessibilityHidden(true)
    }
}

/// Up to three faces, overlapped, for who cheered a workout.
struct FaceStack: View {
    let names: [(name: String, me: Bool)]

    var body: some View {
        HStack(spacing: -7) {
            ForEach(Array(names.prefix(3).enumerated()), id: \.offset) { _, person in
                FriendFace(name: person.name, me: person.me, size: 22)
                    .overlay(Circle().stroke(Palette.surface1, lineWidth: 2))
            }
        }
        .accessibilityHidden(true)
    }
}
