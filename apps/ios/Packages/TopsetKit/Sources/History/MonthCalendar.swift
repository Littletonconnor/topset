import DesignSystem
import SwiftUI

/// The month grid: trained days on a raised tile with a volt dot, today
/// outlined. Chevrons move a month at a time.
struct MonthCalendar: View {
    let grid: MonthGrid
    let trained: Set<String>
    let onMove: (Int) -> Void

    private let columns = Array(repeating: GridItem(.flexible(), spacing: Space.s1), count: 7)

    var body: some View {
        VStack(spacing: Space.s3) {
            HStack {
                Text(grid.interval.start, format: .dateTime.month(.wide).year())
                    .font(.topsetHeadline)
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
        .padding(Space.s4)
        .background(Palette.surface1, in: .rect(cornerRadius: Radius.lg))
        .sensoryFeedback(.selection, trigger: grid.interval)
    }

    @ViewBuilder
    private func day(_ cell: MonthGrid.Cell) -> some View {
        if let number = cell.number, let date = cell.date {
            let didTrain = cell.key.map(trained.contains) ?? false
            VStack(spacing: 2) {
                Text(number.formatted())
                    .font(.topsetCallout)
                    .monospacedDigit()
                    .foregroundStyle(didTrain ? Palette.ink : Palette.ink2)
                Circle().fill(didTrain ? Palette.accent : .clear).frame(width: 5, height: 5)
            }
            .frame(maxWidth: .infinity, minHeight: 40)
            .background(didTrain ? Palette.surface2 : .clear, in: .rect(cornerRadius: Radius.sm))
            .overlay {
                if Calendar.current.isDateInToday(date) {
                    RoundedRectangle(cornerRadius: Radius.sm).strokeBorder(Palette.accentRing, lineWidth: 1.5)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(date, format: .dateTime.weekday(.wide).day().month(.wide)))
            .accessibilityValue(didTrain ? Text("Trained") : Text(verbatim: ""))
        } else {
            Color.clear.frame(minHeight: 40).accessibilityHidden(true)
        }
    }
}
