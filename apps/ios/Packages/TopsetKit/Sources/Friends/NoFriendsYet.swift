import DesignSystem
import SwiftUI

/// Friends before the first one: you on the trail with a place open beside
/// you, what a friend adds, and the way to ask one.
struct NoFriendsYet: View {
    let onAdd: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ComingAlong().frame(height: 190)
            VStack(alignment: .leading, spacing: Space.s3) {
                Text("Bring a friend along")
                    .font(.topsetTitle3)
                    .foregroundStyle(Palette.ink)
                    .accessibilityAddTraits(.isHeader)
                Text("Share your link. You each fill a bar as long as your own plan, and walk and run the same trail.")
                    .font(.topsetCallout)
                    .foregroundStyle(Palette.ink2)
                CardButton("Add friends", systemImage: "person.badge.plus", action: onAdd)
            }
            .padding(Space.s4)
        }
        .cardSurface()
        .clipShape(.rect(cornerRadius: Radius.xl))
    }
}
