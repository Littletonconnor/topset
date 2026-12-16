import DesignSystem
import Store
import SwiftUI

/// What an export holds: workouts, sets and the dates they span. An empty
/// range says when the last workout was, so the lifter knows where to look.
/// Nil while the first count runs, so the tiles keep their place; a count
/// for the previous range shows dimmed until the new one lands.
struct ExportSummaryView: View {
    let summary: ExportCounter.Summary?
    var isStale = false

    var body: some View {
        if let summary, summary.workouts == 0 {
            VStack(alignment: .leading, spacing: Space.s1) {
                Text("No workouts in this range").font(.topsetHeadline).foregroundStyle(Palette.ink)
                Group {
                    if let lastWorkout = summary.lastWorkout {
                        Text(
                            "Your last workout was \(lastWorkout, format: .dateTime.month(.wide).day()). Pick another range to export it."
                        )
                    } else {
                        Text("Workouts you finish show up here to export.")
                    }
                }
                .font(.topsetFootnote)
                .foregroundStyle(Palette.ink2)
            }
            .padding(.vertical, Space.s2)
            .opacity(isStale ? 0.5 : 1)
        } else {
            HStack(alignment: .top, spacing: Space.s4) {
                StatFigure("Workouts", value: summary?.workouts.formatted() ?? "–")
                StatFigure("Sets", value: summary?.sets.formatted() ?? "–")
                StatFigure("Dates", value: summary.map(Self.span) ?? "–")
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, Space.s2)
            .opacity(isStale ? 0.5 : 1)
        }
    }

    /// "Dec 1 – 13", or one day, "Dec 2".
    static func span(_ summary: ExportCounter.Summary) -> String {
        guard let first = summary.first, let last = summary.last else { return "" }
        let style = Date.FormatStyle.dateTime.month(.abbreviated).day()
        guard !Calendar.current.isDate(first, inSameDayAs: last) else { return first.formatted(style) }
        return (first..<max(first, last)).formatted(.interval.month(.abbreviated).day())
    }
}
