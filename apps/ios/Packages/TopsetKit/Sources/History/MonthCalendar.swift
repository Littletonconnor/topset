import DesignSystem
import SwiftUI

/// A month's days on its sky, marked the way Today marks the week: a blue plate for a day trained, gold for one with a
/// new best, a white disc for one the program plans from today on, and a ring round today. Days gone by show only whether you
/// trained, never what you missed. Every day is a button; the one tapped stands on a white tile. Every month draws six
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
    /// The day tapped, whose workouts the list shows.
    var chosen: String?
    let light: TrailLight
    let onSelect: (MonthGrid.Cell) -> Void

    private static let letters: CGFloat = 28
    private static let row: CGFloat = 47
    /// The tile under the tapped day: all its row has, a corner that follows the plate.
    private static let tile: CGFloat = 47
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
            let isChosen = key == chosen
            Button {
                onSelect(cell)
            } label: {
                DayPlate(
                    "\(number)", mark(key), isToday: Calendar.current.isDateInToday(date),
                    // The tile is white whatever the sky, so a date on it takes the day's dark ink.
                    light: isChosen ? .day : light, size: 40
                )
                .background { if isChosen { tile } }
                .frame(maxWidth: .infinity, minHeight: Self.row)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text(date, format: .dateTime.weekday(.wide).day().month(.wide)))
            .accessibilityValue(value(key))
            .accessibilityAddTraits(isChosen ? .isSelected : [])
        } else {
            Color.clear.frame(maxWidth: .infinity, minHeight: Self.row, maxHeight: Self.row).accessibilityHidden(true)
        }
    }

    private var tile: some View {
        RoundedRectangle(cornerRadius: Radius.md)
            .fill(.white)
            .frame(width: Self.tile, height: Self.tile)
    }

    /// What VoiceOver says of a day after its date.
    private func value(_ key: String) -> Text {
        let count = trained[key] ?? 0
        if count > 0 {
            return bests.contains(key) ? Text("New best") : count > 1 ? Text("\(count) workouts") : Text("Trained")
        }
        return planned.contains(key) ? Text("Planned") : rested.contains(key) ? Text("Rest day") : Text(verbatim: "")
    }

    private func mark(_ key: String) -> DayPlate.Mark {
        if trained[key] != nil { return bests.contains(key) ? .best : .trained }
        return planned.contains(key) ? .planned : .plain
    }
}
