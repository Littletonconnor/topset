import DesignSystem
import SwiftUI

/// A month's days on its sky, marked the way Today marks the week: a blue plate for a day trained, gold for one with a
/// new best, a white disc for one the program plans from today on, and a ring round today. Days gone by show only whether you
/// trained, never what you missed. Trained days are buttons that open the day in a sheet. Every month draws six
/// weeks, so the page keeps one height as the months slide past.
struct MonthCalendar: View {
    let grid: MonthGrid
    /// Workouts finished on each day, by its `localDate` key.
    let trained: [String: Int]
    /// Days with a new best.
    var bests: Set<String> = []
    /// Days a planned session was taken off.
    var rested: Set<String> = []
    /// Days the program plans from today on.
    var planned: Set<String> = []
    let light: TrailLight
    let onSelect: (MonthGrid.Cell) -> Void

    private static let letters: CGFloat = 28
    private static let row: CGFloat = 47
    /// Six weeks under their letters, and sky for the lifter's head under the last.
    static let height = letters + row * 6 + 18

    var body: some View {
        // Plain rows, not a lazy grid: every day is on screen, and a lazy one measures them all again as it opens.
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                ForEach(Array(grid.weekdayLetters.enumerated()), id: \.offset) { _, letter in
                    Text(verbatim: letter).font(.topsetLabel)
                        .frame(maxWidth: .infinity, minHeight: Self.letters, maxHeight: Self.letters)
                        .accessibilityHidden(true)
                }
            }
            ForEach(grid.weeks) { week in
                HStack(spacing: 0) {
                    ForEach(week.days) { day($0) }
                }
            }
        }
        .onSky(light)
        .frame(maxHeight: .infinity, alignment: .top)
        // Seven columns of plates: past this size two-digit days overlap.
        .inFixedShape()
        .padding(.horizontal, Space.s4)
    }

    @ViewBuilder
    private func day(_ cell: MonthGrid.Cell) -> some View {
        if let number = cell.number, let date = cell.date, let key = cell.key {
            let count = trained[key] ?? 0
            let plate = DayPlate(
                "\(number)", mark(key), isToday: Calendar.current.isDateInToday(date), light: light, size: 40)
            let label = Text(date, format: .dateTime.weekday(.wide).day().month(.wide))
            if count > 0 {
                Button {
                    onSelect(cell)
                } label: {
                    plate.frame(maxWidth: .infinity, minHeight: Self.row).contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(label)
                .accessibilityValue(
                    bests.contains(key) ? Text("New best") : count > 1 ? Text("\(count) workouts") : Text("Trained"))
            } else {
                plate.frame(maxWidth: .infinity, minHeight: Self.row)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(label)
                    .accessibilityValue(
                        rested.contains(key)
                            ? Text("Rest day") : planned.contains(key) ? Text("Planned") : Text(verbatim: ""))
            }
        } else {
            Color.clear.frame(maxWidth: .infinity, minHeight: Self.row, maxHeight: Self.row).accessibilityHidden(true)
        }
    }

    private func mark(_ key: String) -> DayPlate.Mark {
        if trained[key] != nil { return bests.contains(key) ? .best : .trained }
        return planned.contains(key) && !rested.contains(key) ? .planned : .plain
    }
}
