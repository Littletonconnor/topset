import Contracts
import DesignSystem
import Store
import SwiftUI

/// The lifts you and a friend both do, each with what you have both gained in
/// 12 weeks, or your levels. No weights, so it compares fairly at any size.
struct SharedLiftsCard: View {
    let lifts: [SharedLiftRecord]
    /// The friend's first name.
    let friend: String

    var body: some View {
        if !lifts.isEmpty {
            VStack(alignment: .leading, spacing: Space.s3) {
                SectionLabel("Lifts you both do")
                VStack(spacing: 0) {
                    ForEach(lifts, id: \.exerciseID) { lift in
                        if lift.exerciseID != lifts.first?.exerciseID { Divider().padding(.leading, 72) }
                        row(lift)
                    }
                }
                .cardSurface()
            }
        }
    }

    private func row(_ lift: SharedLiftRecord) -> some View {
        HStack(spacing: Space.s3) {
            ExerciseIcon(lift.exerciseID, size: 44)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: Catalog.name(lift.exerciseID)).font(.topsetHeadline).foregroundStyle(Palette.ink)
                Text(verbatim: SharedLiftText.line(lift, friend: friend))
                    .font(.topsetFootnote)
                    .foregroundStyle(Palette.ink2)
            }
            .maxLines(2)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s2)
        .frame(minHeight: 64)
        .accessibilityElement(children: .combine)
    }
}
