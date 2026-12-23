import DesignSystem
import Store
import SwiftUI

/// The week's full bar, over everything: the bar with its clip on, what the
/// week added up to, who finished it, and Share.
struct FullBarScreen: View {
    let full: FullBar

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(spacing: Space.s6) {
                FullBarPicture(full: full)
                VStack(spacing: 0) {
                    if let last = full.last { row(last) }
                    if full.last != nil, full.furthest != nil { Divider().padding(.leading, 68) }
                    if let furthest = full.furthest { row(furthest) }
                }
                .cardSurface()
            }
            .padding(.horizontal, Space.s4)
            .padding(.vertical, Space.s6)
        }
        .scrollBounceBehavior(.basedOnSize)
        .background(Palette.bg)
        .safeAreaBar(edge: .bottom) {
            VStack(spacing: Space.s2) {
                PrimaryPictureShareLink("Share", picture: FullBarImage(full: full), named: "The week’s full bar")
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

    private func row(_ person: FullBar.Person) -> some View {
        HStack(spacing: Space.s3) {
            FriendFace(id: person.id, name: person.name, color: full.week.colors[person.id])
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: person.line).font(.topsetHeadline).foregroundStyle(Palette.ink)
                Text(verbatim: person.detail).font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, Space.s4)
        .frame(minHeight: 60)
        .accessibilityElement(children: .combine)
    }
}
