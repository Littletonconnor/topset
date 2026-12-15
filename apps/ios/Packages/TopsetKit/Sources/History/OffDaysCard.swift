import DesignSystem
import SwiftUI

/// Under the month's calendar: each day the lifter or their AI changed, on
/// its date, with why. Nothing shows in a month with none.
struct OffDaysCard: View {
    let rows: [OffDays.Row]

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            Text("Changed days").font(.topsetHeadline).foregroundStyle(Palette.ink)
                .accessibilityAddTraits(.isHeader)
                .padding(.horizontal, Space.s1)
            VStack(spacing: 0) {
                ForEach(rows) { row in
                    if row.id != rows.first?.id { Divider().overlay(Palette.separator).padding(.leading, Space.s4) }
                    line(row)
                }
            }
            .cardSurface()
        }
    }

    private func line(_ row: OffDays.Row) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(row.date, format: .dateTime.weekday(.abbreviated).month(.abbreviated).day())
                .font(.topsetFootnote.weight(.semibold)).foregroundStyle(Palette.ink2)
            Text(verbatim: "\(row.name) · \(row.summary)").font(.topsetBody).foregroundStyle(Palette.ink)
            if let reason = row.reason {
                Text(verbatim: reason).font(.topsetCallout).foregroundStyle(Palette.ink2)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Space.s4)
        .accessibilityElement(children: .combine)
    }
}
