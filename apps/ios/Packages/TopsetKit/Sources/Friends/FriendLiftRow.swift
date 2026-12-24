import Contracts
import DesignSystem
import Store
import SwiftUI

/// One lift in a friend's workout: its drawing, a star for a new best, and the top set when they share weights.
struct FriendLiftRow: View {
    let lift: FriendLiftRecord

    var body: some View {
        HStack(spacing: Space.s3) {
            ExerciseIcon(lift.exerciseID, size: 36)
            SideBySide {
                HStack(spacing: Space.s3) {
                    Text(verbatim: Catalog.name(lift.exerciseID))
                        .font(.topsetBody)
                        .foregroundStyle(Palette.ink)
                        .maxLines(2)
                    if lift.newBest { NewBestMark(.star) }
                }
            } trailing: {
                if let top = lift.topSet {
                    Text(verbatim: FriendsText.topSet(top))
                        .font(.topsetBody)
                        .monospacedDigit()
                        .foregroundStyle(Palette.ink2)
                }
            }
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s1)
        .accessibilityElement(children: .combine)
    }
}
