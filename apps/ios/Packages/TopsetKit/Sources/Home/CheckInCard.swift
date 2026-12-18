import DesignSystem
import Foundation
import Store
import SwiftUI

/// Today's card for a week's check-in: the week, its verdict, and one button
/// to read it. Last week's waits until it is opened or a week has passed; in a
/// block's last week the card opens that week's, which holds the next block.
struct CheckInCard: View {
    let checkIn: WeeklyCheckIn
    let open: () -> Void

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: Space.s3) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: headline).font(.topsetHeadline).foregroundStyle(Palette.ink)
                    Text(verbatim: checkIn.verdict).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .accessibilityElement(children: .combine)
                CardButton(
                    checkIn.isLastWeek ? "Check in and plan the next block" : "Read the check-in", .tinted,
                    action: open)
            }
        }
    }

    /// "Week 3 check-in", "Block 2 check-in" in its last week.
    private var headline: String {
        checkIn.isLastWeek
            ? String(localized: "Block \(checkIn.block) check-in")
            : String(localized: "Week \(checkIn.week) check-in")
    }
}
