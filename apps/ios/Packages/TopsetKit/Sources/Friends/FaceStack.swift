import DesignSystem
import SwiftUI

/// Up to three faces, overlapped, each in the colour of their bar.
struct FaceStack: View {
    let people: [PersonBar]
    var size: CGFloat = 36

    var body: some View {
        HStack(spacing: -size / 3) {
            ForEach(people.prefix(3)) { person in
                FriendFace(id: person.id, name: person.displayName, me: person.me, size: size, color: person.color)
                    .overlay(Circle().stroke(Palette.surface1, lineWidth: 2))
            }
        }
        .accessibilityHidden(true)
    }
}
