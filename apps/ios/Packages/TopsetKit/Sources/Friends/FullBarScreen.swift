import Contracts
import DesignSystem
import Store
import SwiftUI

/// The lifter's full bar, over everything: the bar with its clip on, what
/// their week added up to, which friends filled theirs too, and Share.
struct FullBarScreen: View {
    let full: FullBar

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(spacing: Space.s6) {
                FullBarPicture(full: full)
                if let others = FriendsText.everyone(full.others.map(\.name)) {
                    HStack(spacing: Space.s3) {
                        FaceStack(
                            people: full.others.map { CheererRecord(athleteID: $0.id, displayName: $0.displayName) },
                            size: 36,
                            colors: full.others.reduce(into: [:]) { $0[$1.id] = $1.color })
                        Text("\(others) filled theirs too").font(.topsetHeadline).foregroundStyle(Palette.ink)
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, Space.s4)
                    .padding(.vertical, Space.s2)
                    .frame(minHeight: 60)
                    .cardSurface()
                    .accessibilityElement(children: .combine)
                }
            }
            .padding(.horizontal, Space.s4)
            .padding(.vertical, Space.s6)
        }
        .scrollBounceBehavior(.basedOnSize)
        .background(Palette.bg)
        .safeAreaBar(edge: .bottom) {
            VStack(spacing: Space.s2) {
                PrimaryPictureShareLink("Share", picture: FullBarImage(full: full), named: "Your full bar")
                SecondaryButton("Done") { dismiss() }
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s2)
        }
        .environment(\.colorScheme, .dark)
        // The status bar too, which reads the window and not the environment.
        .preferredColorScheme(.dark)
        .cueOnAppear(.challengeWon)
    }
}
