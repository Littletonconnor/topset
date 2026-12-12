import DesignSystem
import SwiftUI

/// Up to three figures in one card, big rounded numbers over small grey
/// labels, split by hairlines: the same card as History's counts.
struct StatCells: View {
    struct Cell: Hashable {
        let value: String
        let label: String
        /// Volt as text, for a gain.
        var accent = false
    }

    let cells: [Cell]

    var body: some View {
        HStack(spacing: 0) {
            ForEach(Array(cells.enumerated()), id: \.offset) { index, cell in
                if index > 0 { Divider().overlay(Palette.separator) }
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: cell.value)
                        .font(.system(.title, design: .rounded, weight: .bold))
                        .monospacedDigit()
                        .foregroundStyle(cell.accent ? Palette.accentText : Palette.ink)
                        .lineLimit(1).minimumScaleFactor(0.7)
                    Text(verbatim: cell.label).font(.topsetFootnote).foregroundStyle(Palette.ink2).lineLimit(1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(Space.s4)
                .accessibilityElement(children: .combine)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .background(Palette.surface1, in: .rect(cornerRadius: Radius.xl))
    }
}
