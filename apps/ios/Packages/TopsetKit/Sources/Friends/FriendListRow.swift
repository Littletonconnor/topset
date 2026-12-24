import Contracts
import DesignSystem
import SwiftUI

/// A friend's face, name and this week, with a plate for each day done, as a plain list row.
struct FriendListRow: View {
    let person: FriendRecord
    let color: PlateColor?

    var body: some View {
        HStack(spacing: Space.s3) {
            FriendFace(id: person.athleteID, name: person.displayName, color: color)
            SideBySide {
                Text(verbatim: person.displayName)
                    .font(.topsetBody)
                    .foregroundStyle(Palette.ink)
                    .maxLines(2)
            } trailing: {
                if let week = person.week, let days = FriendsText.week(week) {
                    VStack(alignment: .trailing, spacing: Space.s1) {
                        PlateCount(done: week.trained, planned: week.planned, color: color ?? .red)
                        Text(verbatim: days)
                            .font(.topsetFootnote)
                            .monospacedDigit()
                            .foregroundStyle(Palette.ink2)
                    }
                }
            }
        }
        .frame(minHeight: 56)
        .accessibilityElement(children: .combine)
    }
}
