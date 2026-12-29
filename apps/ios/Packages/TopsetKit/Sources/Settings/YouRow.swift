import DesignSystem
import SwiftUI

/// One row of You: an icon, what it opens, and what it is set to when that is worth knowing from here.
struct YouRow: View {
    static let inset = Space.s4 + 30 + Space.s3

    private let title: LocalizedStringKey
    private let value: String?
    private let symbol: String
    private let needsYou: Bool

    /// - Parameter needsYou: the value is something to put right, in orange.
    init(_ title: LocalizedStringKey, value: String? = nil, symbol: String, needsYou: Bool = false) {
        self.title = title
        self.value = value
        self.symbol = symbol
        self.needsYou = needsYou
    }

    var body: some View {
        HStack(spacing: Space.s3) {
            RowIcon(symbol)
            SideBySide {
                Text(title).foregroundStyle(Palette.ink)
            } trailing: {
                if let value {
                    Text(verbatim: value)
                        .monospacedDigit()
                        .foregroundStyle(needsYou ? Palette.attention : Palette.ink2)
                        .maxLines(1)
                }
            }
            .font(.topsetBody)
            Chevron()
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s2)
        .frame(minHeight: 48)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}

/// Rows of You in one card, a line between each.
struct YouRows<Rows: View>: View {
    @ViewBuilder let rows: Rows

    var body: some View {
        VStack(spacing: 0) {
            Group(subviews: rows) { rows in
                ForEach(rows) { row in
                    if row.id != rows.first?.id { Divider().overlay(Palette.separator).padding(.leading, YouRow.inset) }
                    row
                }
            }
        }
        .buttonStyle(.plain)
        .cardSurface()
    }
}
