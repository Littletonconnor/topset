import DesignSystem
import SwiftUI

/// The month grid: trained days on a blue disc, a dot under the number when
/// there were two workouts or more, today ringed, a day taken off (a rest
/// day, or a session moved away) in a dashed ring, days still to come dimmed.
/// Trained days are buttons that open the day, zooming out of the disc.
/// Chevrons, or a swipe across the card, move a month at a time, as in
/// Calendar; away from this month, Today comes back to it.
struct MonthCalendar: View {
    let grid: MonthGrid
    /// Workouts finished on each day, by its `localDate` key.
    let trained: [String: Int]
    /// Days a planned session was taken off, by `localDate` key.
    var rested: Set<String> = []
    let onMove: (Int) -> Void
    let onSelect: (MonthGrid.Cell) -> Void

    private let columns = Array(repeating: GridItem(.flexible(), spacing: Space.s1), count: 7)
    /// At the accessibility text sizes the arrows move under the month's name.
    @Environment(\.dynamicTypeSize) private var typeSize

    /// A month arrow, a full touch target around the small chevron.
    private func arrow(_ title: LocalizedStringKey, systemImage: String) -> some View {
        Label(title, systemImage: systemImage)
            .frame(minWidth: HitTarget.min, minHeight: HitTarget.min)
            .contentShape(.rect)
    }

    var body: some View {
        VStack(spacing: Space.s3) {
            let header =
                typeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 0)) : AnyLayout(HStackLayout())
            header {
                Text(grid.interval.start, format: .dateTime.month(.wide).year())
                    .font(.topsetTitle3)
                    .foregroundStyle(Palette.ink)
                    .accessibilityAddTraits(.isHeader)
                if !typeSize.isAccessibilitySize { Spacer() }
                HStack(spacing: 0) {
                    if monthsAway > 0 {
                        Button("Today") { onMove(monthsAway) }
                            .font(.topsetBody)
                            .frame(minHeight: HitTarget.min)
                            .padding(.horizontal, Space.s2)
                    }
                    Button(action: { onMove(-1) }, label: { arrow("Previous month", systemImage: "chevron.left") })
                    Button(action: { onMove(1) }, label: { arrow("Next month", systemImage: "chevron.right") })
                        .disabled(monthsAway == 0)
                }
            }
            .labelStyle(.iconOnly)
            .buttonStyle(.borderless)
            .fontWeight(.semibold)
            .foregroundStyle(Palette.accentText)
            .padding(.horizontal, Space.s2)
            LazyVGrid(columns: columns, spacing: Space.s1) {
                ForEach(Array(grid.weekdayLetters.enumerated()), id: \.offset) { _, letter in
                    Text(verbatim: letter).font(.topsetLabel).foregroundStyle(Palette.ink2)
                        .accessibilityHidden(true)
                }
                ForEach(grid.cells) { cell in
                    day(cell)
                }
            }
            // Seven columns of 38 pt discs: past this size two-digit days overlap.
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        }
        .padding(.horizontal, Space.s3)
        .padding(.vertical, Space.s4)
        .cardSurface()
        .contentShape(.rect)
        // Alongside the scroll, so a vertical drag still scrolls the page.
        .simultaneousGesture(swipe)
        .cue(.selection, trigger: grid.interval)
    }

    /// Months between this one and the month shown; 0 on this month.
    private var monthsAway: Int {
        let calendar = Calendar.current
        let shown = calendar.dateComponents([.year, .month], from: grid.interval.start)
        let now = calendar.dateComponents([.year, .month], from: .now)
        return max(0, ((now.year ?? 0) - (shown.year ?? 0)) * 12 + (now.month ?? 0) - (shown.month ?? 0))
    }

    /// A mostly sideways swipe: right to the month before, left to the next.
    private var swipe: some Gesture {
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

    @ViewBuilder
    private func day(_ cell: MonthGrid.Cell) -> some View {
        if let number = cell.number, let date = cell.date {
            let count = cell.key.flatMap { trained[$0] } ?? 0
            let label = Text(date, format: .dateTime.weekday(.wide).day().month(.wide))
            if count > 0 {
                Button {
                    onSelect(cell)
                } label: {
                    disc(number, date: date, count: count)
                }
                .buttonStyle(.plain)
                .zoomSource(cell.key.map(MonthView.Day.zoomID))
                .accessibilityLabel(label)
                .accessibilityValue(count > 1 ? Text("\(count) workouts") : Text("Trained"))
            } else {
                let isRest = cell.key.map { rested.contains($0) } ?? false
                disc(number, date: date, count: 0, rested: isRest)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(label)
                    .accessibilityValue(isRest ? Text("Rest day") : Text(verbatim: ""))
            }
        } else {
            Color.clear.frame(minHeight: 44).accessibilityHidden(true)
        }
    }

    private func disc(_ number: Int, date: Date, count: Int, rested: Bool = false) -> some View {
        let didTrain = count > 0
        return Text(number.formatted())
            .font(.system(.callout, design: .rounded, weight: didTrain ? .semibold : .regular))
            .monospacedDigit()
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .foregroundStyle(didTrain ? Palette.onAccent : date > .now ? Palette.ink2 : Palette.ink)
            .frame(width: 38, height: 38)
            .background(didTrain ? Palette.accent : .clear, in: .circle)
            .overlay(alignment: .bottom) {
                if count > 1 {
                    Circle().fill(Palette.onAccent.opacity(0.6)).frame(width: 4, height: 4).padding(.bottom, 4)
                }
            }
            .overlay {
                if rested && !Calendar.current.isDateInToday(date) {
                    Circle().strokeBorder(Palette.ink2, style: StrokeStyle(lineWidth: 1.5, dash: [3, 3]))
                }
            }
            .overlay {
                if Calendar.current.isDateInToday(date) {
                    Circle().strokeBorder(Palette.accentText, lineWidth: 2)
                        .padding(didTrain ? -3 : 0)
                }
            }
            .frame(maxWidth: .infinity, minHeight: 44)
            .contentShape(.rect)
    }
}
