import DesignSystem
import SwiftUI

/// Do I show up? Days trained this calendar month, the same blue days the
/// History calendar shows, against last month. Medium and large add the two
/// months before as grids. It counts days, never a streak, so rest days
/// cost nothing.
struct ConsistencyWidget: View {
    let data: HomeData
    let size: WidgetSizeClass

    var body: some View {
        WidgetTile(
            label: "Days trained", systemImage: "checkmark.seal.fill", tint: Palette.accentText, size: size,
            corner: size == .small ? this?.name : "3 months", verdict: verdict, opens: true
        ) {
            if let this {
                switch size {
                case .small:
                    HStack(alignment: .bottom) {
                        WidgetNumber(value: "\(this.trained)")
                        Spacer(minLength: Space.s2)
                        MonthSquares(month: this, cell: 8, gap: 2)
                    }
                    .frame(maxHeight: .infinity, alignment: .bottom)
                case .medium:
                    HStack(alignment: .bottom) {
                        WidgetNumber(value: "\(this.trained)", unit: "in \(this.name)")
                        Spacer(minLength: Space.s2)
                        months(cell: 7, gap: 2)
                    }
                    .frame(maxHeight: .infinity, alignment: .bottom)
                case .large:
                    VStack(alignment: .leading, spacing: Space.s4) {
                        WidgetNumber(value: "\(this.trained)", unit: "in \(this.name)")
                        months(cell: 11, gap: 3)
                    }
                }
            }
        }
    }

    /// The three months side by side, each named with its count: "Nov · 12".
    private func months(cell: CGFloat, gap: CGFloat) -> some View {
        HStack(alignment: .bottom, spacing: Space.s3) {
            ForEach(Array(data.months.enumerated()), id: \.offset) { _, month in
                VStack(spacing: Space.s1) {
                    MonthSquares(month: month, cell: cell, gap: gap)
                    Text(verbatim: "\(month.name) · \(month.trained)")
                        .font(.caption2.weight(.medium)).monospacedDigit()
                        .foregroundStyle(Palette.ink2)
                }
            }
        }
    }

    private var this: MonthDays? { data.months.last }

    /// Against last month: green when ahead, grey otherwise.
    private var verdict: Verdict? {
        guard let this, data.months.count >= 2 else { return nil }
        let last = data.months[data.months.count - 2]
        guard let words = MonthDays.comparison(this: this, last: last) else { return nil }
        return this.trained > last.trained ? .up(words) : .neutral(words)
    }
}

/// A month as a grid of small squares, Monday first: blue on a day trained,
/// a ring on today, faint for days still ahead.
private struct MonthSquares: View {
    let month: MonthDays
    let cell: CGFloat
    let gap: CGFloat

    var body: some View {
        let columns = Array(repeating: GridItem(.fixed(cell), spacing: gap), count: 7)
        LazyVGrid(columns: columns, alignment: .leading, spacing: gap) {
            ForEach(0..<month.leading, id: \.self) { _ in Color.clear.frame(width: cell, height: cell) }
            ForEach(month.days) { day in
                RoundedRectangle(cornerRadius: cell / 4)
                    .fill(day.trained ? Palette.accent : Palette.track)
                    .opacity(day.isFuture ? 0.4 : 1)
                    .overlay {
                        if day.isToday {
                            RoundedRectangle(cornerRadius: cell / 4).strokeBorder(Palette.accentText, lineWidth: 1.5)
                        }
                    }
                    .frame(width: cell, height: cell)
            }
        }
        .fixedSize()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: month.name))
        .accessibilityValue(Text(month.trained == 1 ? "1 day trained" : "\(month.trained) days trained"))
    }
}
