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
                if !full.others.isEmpty {
                    VStack(spacing: 0) {
                        ForEach(full.others) { friend in
                            if friend.id != full.others.first?.id { Divider().padding(.leading, 68) }
                            row(friend)
                        }
                    }
                    .cardSurface()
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

    private func row(_ person: PersonBar) -> some View {
        HStack(spacing: Space.s3) {
            FriendFace(id: person.id, name: person.displayName, color: person.color)
            VStack(alignment: .leading, spacing: 2) {
                Text("\(person.name) filled theirs too").font(.topsetHeadline).foregroundStyle(Palette.ink)
                Text(verbatim: person.countOfWorkouts).font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, Space.s4)
        .frame(minHeight: 60)
        .accessibilityElement(children: .combine)
    }
}
