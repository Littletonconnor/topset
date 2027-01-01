import DesignSystem
import Store
import SwiftUI

/// A workout on its day with the lift that says most about it, or what changed about a planned one, and why.
struct MonthRow: View {
    static let drawing: CGFloat = 48
    static let inset = Space.s4 + drawing + Space.s3

    private let entry: MonthEntry
    /// The day is named over the list, so a row says the time instead.
    private let isOnItsDay: Bool

    init(_ entry: MonthEntry, isOnItsDay: Bool = false) {
        self.entry = entry
        self.isOnItsDay = isOnItsDay
    }

    var body: some View {
        HStack(spacing: Space.s3) {
            switch entry {
            case .workout(let row):
                ExerciseIcon(row.exerciseID, size: Self.drawing)
                VStack(alignment: .leading, spacing: 2) {
                    SideBySide(alignment: .firstTextBaseline) {
                        isOnItsDay ? small(Text(row.date, format: .dateTime.hour().minute())) : day
                    } trailing: {
                        if row.isBest { NewBestMark() }
                    }
                    words(title: row.name, detail: row.lead)
                }
                Chevron()
            case .planned(let row):
                ExerciseIcon(row.exerciseID, size: Self.drawing)
                VStack(alignment: .leading, spacing: 2) {
                    small(Text("Planned"))
                    words(title: row.name, detail: row.lifts)
                }
                Spacer(minLength: 0)
                Chevron()
            case .change(let row):
                RowIcon("calendar").frame(width: Self.drawing)
                VStack(alignment: .leading, spacing: 2) {
                    if !isOnItsDay { day }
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

    private var day: Text {
        small(Text(entry.date, format: .dateTime.weekday(.wide).month(.abbreviated).day()))
    }

    private func small(_ text: Text) -> Text {
        text.font(.topsetFootnote).foregroundStyle(Palette.ink2)
    }

    @ViewBuilder
    private func words(title: String, detail: String) -> some View {
        Text(verbatim: title).font(.topsetHeadline).foregroundStyle(Palette.ink)
        if !detail.isEmpty {
            Text(verbatim: detail).font(.topsetFootnote).monospacedDigit().foregroundStyle(Palette.ink2)
        }
    }
}
