import Contracts
import DesignSystem
import SwiftUI

/// A club's finished months, newest first: distance against the goal, the
/// lifter's own part, and a flag on the ones reached.
struct ClubMonthsCard: View {
    let months: [ClubMonthRecord]

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            SectionLabel("Months before")
            VStack(spacing: 0) {
                ForEach(Array(months.enumerated()), id: \.element.id) { index, month in
                    if index > 0 { Divider().padding(.leading, Space.s4) }
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: ClubText.pastMonth(month))
                                .font(.topsetBody).monospacedDigit().foregroundStyle(Palette.ink)
                            if let part = ClubText.part(month) {
                                Text(verbatim: part).font(.topsetFootnote).monospacedDigit()
                                    .foregroundStyle(Palette.ink2)
                            }
                        }
                        Spacer(minLength: Space.s2)
                        if month.reached {
                            Image(systemName: "flag.checkered")
                                .foregroundStyle(Palette.ink2)
                                .accessibilityLabel("Reached")
                        }
                    }
                    .padding(.horizontal, Space.s4)
                    .padding(.vertical, Space.s2)
                    .frame(minHeight: 44)
                    .accessibilityElement(children: .combine)
                }
            }
            .cardSurface()
        }
    }
}
