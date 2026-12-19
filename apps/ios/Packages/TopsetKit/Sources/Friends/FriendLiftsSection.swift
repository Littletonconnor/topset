import Contracts
import DesignSystem
import Store
import SwiftUI

/// The lifts you and a friend both log, with each of your levels side by
/// side. Levels only: no weights, so it compares fairly at any size.
struct FriendLiftsSection: View {
    let lifts: [SharedLiftRecord]
    let name: String

    var body: some View {
        if !lifts.isEmpty {
            VStack(alignment: .leading, spacing: Space.s3) {
                SectionLabel("Lifts you both do")
                VStack(spacing: 0) {
                    ForEach(Array(lifts.enumerated()), id: \.element.exerciseID) { index, lift in
                        if index > 0 { Divider().padding(.leading, 64) }
                        row(lift)
                    }
                }
                .cardSurface()
            }
        }
    }

    private func row(_ lift: SharedLiftRecord) -> some View {
        HStack(spacing: Space.s3) {
            ExerciseIcon(lift.exerciseID, size: 36)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: Catalog.name(lift.exerciseID))
                    .font(.topsetBody)
                    .foregroundStyle(Palette.ink)
                    .lineLimit(1)
                Text(verbatim: "You: \(FriendsText.level(lift.mine)) · \(name): \(FriendsText.level(lift.theirs))")
                    .font(.topsetFootnote)
                    .foregroundStyle(Palette.ink2)
                    .lineLimit(2)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s2)
        .frame(minHeight: 56)
        .accessibilityElement(children: .combine)
    }
}
