import DesignSystem
import SwiftUI

/// The month grid: trained days on a volt disc, today ringed, days still to
/// come dimmed. Chevrons move a month at a time.
struct MonthCalendar: View {
    let grid: MonthGrid
    let trained: Set<String>
    let onMove: (Int) -> Void

    private let columns = Array(repeating: GridItem(.flexible(), spacing: Space.s1), count: 7)

    var body: some View {
        VStack(spacing: Space.s3) {
            HStack {
                Text(grid.interval.start, format: .dateTime.month(.wide).year())
                    .font(.topsetTitle3)
                    .foregroundStyle(Palette.ink)
                Spacer()
                Button("Previous month", systemImage: "chevron.left") { onMove(-1) }
                Button("Next month", systemImage: "chevron.right") { onMove(1) }
                    .disabled(grid.interval.end > .now)
            }
            .labelStyle(.iconOnly)
            .buttonStyle(.borderless)
            .fontWeight(.semibold)
            .foregroundStyle(Palette.accentText)
            LazyVGrid(columns: columns, spacing: Space.s1) {
                ForEach(Array(grid.weekdayLetters.enumerated()), id: \.offset) { _, letter in
                    Text(verbatim: letter).font(.topsetLabel).foregroundStyle(Palette.ink3)
                }
                ForEach(grid.cells) { cell in
                    day(cell)
                }
            }
        }
        .padding(.horizontal, Space.s3)
        .padding(.vertical, Space.s4)
        .background(Palette.surface1, in: .rect(cornerRadius: Radius.lg))
        .sensoryFeedback(.selection, trigger: grid.interval)
    }

    @ViewBuilder
    private func day(_ cell: MonthGrid.Cell) -> some View {
        if let number = cell.number, let date = cell.date {
            let didTrain = cell.key.map(trained.contains) ?? false
            let isToday = Calendar.current.isDateInToday(date)
            Text(number.formatted())
                .font(.system(.callout, design: .default, weight: didTrain ? .bold : .semibold))
                .monospacedDigit()
                .foregroundStyle(didTrain ? Palette.onAccent : date > .now ? Palette.ink3 : Palette.ink)
                .frame(width: 38, height: 38)
                .background(didTrain ? Palette.accent : .clear, in: .circle)
                .overlay {
                    if isToday { Circle().strokeBorder(Palette.accentText, lineWidth: 2) }
                }
                .frame(maxWidth: .infinity, minHeight: 44)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(date, format: .dateTime.weekday(.wide).day().month(.wide)))
                .accessibilityValue(didTrain ? Text("Trained") : Text(verbatim: ""))
        } else {
            Color.clear.frame(minHeight: 44).accessibilityHidden(true)
        }
    }
}
