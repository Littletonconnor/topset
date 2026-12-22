import DesignSystem
import SwiftUI

/// A lift's records side by side, or one under another at the largest text
/// sizes: the number, when, and a gold dot when it was set in the latest
/// session.
struct RecordsCard: View {
    let records: LiftRecords

    @Environment(\.dynamicTypeSize) private var typeSize

    private var columns: AnyLayout {
        typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 0))
            : AnyLayout(HStackLayout(alignment: .top, spacing: 0))
    }

    var body: some View {
        columns {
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
                            Text(verbatim: unit).font(.topsetFootnote.weight(.semibold)).foregroundStyle(Palette.ink2)
                        }
                    }
                    HStack(spacing: Space.s1) {
                        if cell.isNew {
                            NewBestMark(.star).accessibilityHidden(true)
                        }
                        Text(verbatim: cell.detail)
                    }
                    .font(.topsetFootnote).foregroundStyle(cell.isNew ? Palette.record : Palette.ink2)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(Space.s3)
                .accessibilityElement(children: .combine)
                .accessibilityValue(cell.isNew ? Text("New best") : Text(verbatim: ""))
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .cardSurface()
    }
}
