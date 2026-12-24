import Contracts
import DesignSystem
import Store
import SwiftUI

/// The lifts you and a friend both do, each with what you have both gained in
/// 12 weeks, or your levels. No weights, so it compares fairly at any size.
/// A lift the friend shows in History opens there, on them.
struct SharedLiftsCard: View {
    let lifts: [SharedLiftRecord]
    let friend: FriendRecord

    var body: some View {
        if !lifts.isEmpty {
            VStack(alignment: .leading, spacing: Space.s3) {
                SectionLabel("Lifts you both do")
                VStack(spacing: 0) {
                    ForEach(lifts, id: \.exerciseID) { lift in
                        if lift.exerciseID != lifts.first?.exerciseID { Divider().padding(.leading, 72) }
                        if friend.lifts.contains(lift.exerciseID) {
                            NavigationLink(
                                value: FriendLiftRoute(exerciseID: lift.exerciseID, friendID: friend.athleteID)
                            ) { row(lift, opens: true) }
                            .buttonStyle(.plain)
                        } else {
                            row(lift, opens: false)
                        }
                    }
                }
                .cardSurface()
            }
        }
    }

    private func row(_ lift: SharedLiftRecord, opens: Bool) -> some View {
        HStack(spacing: Space.s3) {
            ExerciseIcon(lift.exerciseID, size: 44)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: Catalog.name(lift.exerciseID)).font(.topsetHeadline).foregroundStyle(Palette.ink)
                Text(verbatim: SharedLiftText.line(lift, friend: friend.firstName))
                    .font(.topsetFootnote)
                    .foregroundStyle(Palette.ink2)
            }
            .maxLines(2)
            Spacer(minLength: 0)
            if opens { Chevron() }
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s2)
        .frame(minHeight: 64)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}
