import DesignSystem
import SwiftUI

/// A lift's records side by side: the number, when, and a gold dot when it
/// was set in the latest session.
struct RecordsCard: View {
    let records: LiftRecords

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            ForEach(Array(records.cells.enumerated()), id: \.element.id) { index, cell in
                if index > 0 { Divider().overlay(Palette.separator) }
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: cell.title)
                        .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                        .lineLimit(2).fixedSize(horizontal: false, vertical: true)
                    HStack(alignment: .firstTextBaseline, spacing: 2) {
                        Text(verbatim: cell.value)
                            .font(.system(.title3, design: .rounded, weight: .bold)).monospacedDigit()
                            .foregroundStyle(Palette.ink)
                            .minimumScaleFactor(0.7).lineLimit(1)
                        if let unit = cell.unit {
                            Text(verbatim: unit).font(.topsetFootnote.weight(.semibold)).foregroundStyle(Palette.ink3)
                        }
                    }
                    HStack(spacing: Space.s1) {
                        if cell.isNew {
                            Circle().fill(Palette.record).frame(width: 7, height: 7)
                        }
                        Text(verbatim: cell.detail)
                    }
                    .font(.topsetFootnote).foregroundStyle(cell.isNew ? Palette.record : Palette.ink3)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(Space.s3)
                .accessibilityElement(children: .combine)
                .accessibilityValue(cell.isNew ? Text("New record") : Text(verbatim: ""))
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .cardSurface()
    }
}
