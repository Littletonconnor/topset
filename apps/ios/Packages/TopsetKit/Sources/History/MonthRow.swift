import DesignSystem
import Store
import SwiftUI

/// A workout on its day with the lift that says most about it, or what changed about a planned one, and why.
struct MonthRow: View {
    static let drawing: CGFloat = 48
    static let inset = Space.s4 + drawing + Space.s3

    private let entry: MonthEntry

    init(_ entry: MonthEntry) {
        self.entry = entry
    }

    var body: some View {
        HStack(spacing: Space.s3) {
            switch entry {
            case .workout(let row):
                ExerciseIcon(row.exerciseID, size: Self.drawing)
                VStack(alignment: .leading, spacing: 2) {
                    SideBySide(alignment: .firstTextBaseline) {
                        day
                    } trailing: {
                        if row.isBest { NewBestMark() }
                    }
                    words(title: row.name, detail: row.lead)
                }
                Chevron()
            case .change(let row):
                RowIcon("calendar").frame(width: Self.drawing)
                VStack(alignment: .leading, spacing: 2) {
                    day
                    words(
                        title: "\(row.name), \(row.summary.prefix(1).lowercased())\(row.summary.dropFirst())",
                        detail: row.reason ?? "")
                }
                Spacer(minLength: 0)
            }
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s3)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }

    private var day: some View {
        Text(entry.date, format: .dateTime.weekday(.wide).month(.abbreviated).day())
            .font(.topsetFootnote).foregroundStyle(Palette.ink2)
    }

    @ViewBuilder
    private func words(title: String, detail: String) -> some View {
        Text(verbatim: title).font(.topsetHeadline).foregroundStyle(Palette.ink)
        if !detail.isEmpty {
            Text(verbatim: detail).font(.topsetFootnote).monospacedDigit().foregroundStyle(Palette.ink2)
        }
    }
}
