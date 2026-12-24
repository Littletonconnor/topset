import DesignSystem
import SwiftUI

/// Friends before the first one: you under one end of a bar with the other
/// end open, what a friend adds, and the way to ask one.
struct NoFriendsYet: View {
    let onAdd: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            TrainingTogether().frame(height: 190)
            VStack(alignment: .leading, spacing: Space.s3) {
                Text("Bring a friend along")
                    .font(.topsetTitle3)
                    .foregroundStyle(Palette.ink)
                    .accessibilityAddTraits(.isHeader)
                Text(
                    "Share your link. Then challenge each other on the week’s workouts, one lift, or your cardio."
                )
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
