import DesignSystem
import Store
import SwiftUI

/// The month in one card, marked the way Home marks the week: the month's
/// name, then how many days you trained ("9 days this month · 2 this week"),
/// then the grid. A day lifted is a blue disc, with a blue dot under it when
/// it held two workouts or more; a day the program plans, from today on, has
/// a grey dot under it; today is ringed; a planned day taken off (a rest day,
/// or a session moved away) has a dashed ring. Days gone by show only whether
/// you lifted, never what you missed.
/// Lifted days are buttons that open the day, zooming out of the disc.
/// Chevrons, or a swipe across the card, move a month at a time, as in
/// Calendar; away from this month, Today comes back to it.
struct MonthCalendar: View {
    let grid: MonthGrid
    /// Workouts finished on each day, by its `localDate` key.
    let trained: [String: Int]
    /// Days a planned session was taken off, by `localDate` key.
    var rested: Set<String> = []
    /// Days the program plans from today on, by `localDate` key.
    var planned: Set<String> = []
    /// The count under the month's name; nil hides it (a month with no workouts).
    var summary: MonthSummary?
    let onMove: (Int) -> Void
    let onSelect: (MonthGrid.Cell) -> Void

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 0), count: 7)
    /// At the accessibility text sizes the arrows move under the month's name.
    @Environment(\.dynamicTypeSize) var typeSize
    /// The disc grows with the text, never past a seventh of the card.
    @ScaledMetric(relativeTo: .body) private var diameter: CGFloat = 36

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            VStack(alignment: .leading, spacing: Space.s1) {
                header
                if let summary { count(summary) }
            }
            .padding(.horizontal, Space.s2)
            LazyVGrid(columns: columns, spacing: Space.s1) {
                ForEach(Array(grid.weekdayLetters.enumerated()), id: \.offset) { index, letter in
                    Text(verbatim: letter).font(.topsetLabel)
                        .foregroundStyle(index == todayColumn ? Palette.ink : Palette.ink3)
                        .padding(.bottom, Space.s1)
                        .accessibilityHidden(true)
                }
                ForEach(grid.cells) { cell in
                    day(cell)
                }
            }
            // Seven columns of discs: past this size two-digit days overlap.
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
            if hasMarks { legend.padding(.horizontal, Space.s2) }
        }
        .padding(.horizontal, Space.s3)
        .padding(.top, Space.s4)
        .padding(.bottom, Space.s3)
        .cardSurface()
        .contentShape(.rect)
        // Alongside the scroll, so a vertical drag still scrolls the page.
        .simultaneousGesture(swipe)
        .cue(.selection, trigger: grid.interval)
    }

    // MARK: Days

    @ViewBuilder
    private func day(_ cell: MonthGrid.Cell) -> some View {
        if let number = cell.number, let date = cell.date {
            let count = cell.key.flatMap { trained[$0] } ?? 0
            let label = Text(date, format: .dateTime.weekday(.wide).day().month(.wide))
            if count > 0 {
                Button {
                    onSelect(cell)
                } label: {
                    mark(number, date: date, key: cell.key, count: count)
                }
                .buttonStyle(.plain)
                .zoomSource(cell.key.map(MonthView.Day.zoomID))
                .accessibilityLabel(label)
                .accessibilityValue(count > 1 ? Text("\(count) workouts") : Text("Lifted"))
            } else {
                let isRest = cell.key.map { rested.contains($0) } ?? false
                let isPlanned = cell.key.map { planned.contains($0) } ?? false
                mark(number, date: date, key: cell.key, count: 0)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(label)
                    .accessibilityValue(
                        isRest ? Text("Rest day") : isPlanned ? Text("Planned") : Text(verbatim: ""))
            }
        } else {
            Color.clear.frame(minHeight: HitTarget.min).accessibilityHidden(true)
        }
    }

    /// One day: its disc with the date, and the dot under it.
    private func mark(_ number: Int, date: Date, key: String?, count: Int) -> some View {
        let lifted = count > 0
        let isToday = Calendar.current.isDateInToday(date)
        let isRest = !lifted && key.map { rested.contains($0) } == true
        let isPlanned = !lifted && !isRest && key.map { planned.contains($0) } == true
        let size = min(diameter, 44)
        return VStack(spacing: 3) {
            Text(number.formatted())
                .font(.system(.body, design: .rounded, weight: lifted || isToday ? .semibold : .regular))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .foregroundStyle(lifted ? Palette.onAccent : date > .now && !isToday ? Palette.ink2 : Palette.ink)
                .frame(width: size, height: size)
                .background(lifted ? Palette.accent : .clear, in: .circle)
                .overlay {
                    if isRest && !isToday {
                        Circle().strokeBorder(Palette.ink3, style: StrokeStyle(lineWidth: 1.5, dash: [3, 3]))
                    }
                }
                .overlay {
                    if isToday {
                        Circle().strokeBorder(Palette.accentText, lineWidth: 2).padding(lifted ? -4 : 0)
                    }
                }
            Circle()
                .fill(count > 1 ? Palette.accentText : isPlanned ? Palette.ink3 : .clear)
                .frame(width: 5, height: 5)
        }
        .frame(maxWidth: .infinity, minHeight: HitTarget.min)
        .contentShape(.rect)
    }

    // MARK: Moving

    /// The weekday column today falls in, on this month only.
    var todayColumn: Int? {
        guard monthsAway == 0 else { return nil }
        let calendar = Calendar.iso
        let weekday = calendar.component(.weekday, from: .now)
        return (weekday - calendar.firstWeekday + 7) % 7
    }

    /// Months between this one and the month shown; 0 on this month.
    var monthsAway: Int {
        let calendar = Calendar.current
        let shown = calendar.dateComponents([.year, .month], from: grid.interval.start)
        let now = calendar.dateComponents([.year, .month], from: .now)
        return max(0, ((now.year ?? 0) - (shown.year ?? 0)) * 12 + (now.month ?? 0) - (shown.month ?? 0))
    }

    /// A mostly sideways swipe: right to the month before, left to the next.
    var swipe: some Gesture {
        DragGesture(minimumDistance: 24)
            .onEnded { drag in
                let across = drag.translation.width
                guard abs(across) > 60, abs(across) > abs(drag.translation.height) * 1.5 else { return }
                if across > 0 {
                    onMove(-1)
                } else if monthsAway > 0 {
                    onMove(1)
                }
            }
    }
}
