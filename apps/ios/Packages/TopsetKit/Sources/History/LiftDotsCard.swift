import DesignSystem
import SwiftUI
import Training

/// The two things a lift's page is for, over one chart: the weight now and how
/// it moved, and how often you do the lift. Touching a dot swaps them for that
/// day's sets.
struct LiftDotsCard: View {
    @Binding var period: ExerciseScreen.Period
    /// The ranges to offer; the control goes when there is nothing to choose.
    let periods: [ExerciseScreen.Period]
    let lift: LiftDots
    /// The lifter's own dots behind a friend's, and the friend's colour.
    var behind: LiftDots?
    var color = Palette.statusUp
    /// The fewest dots worth a chart.
    var fewest = 1
    @Binding var selected: LiftDots.Dot?

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: Space.s4) {
                if !periods.isEmpty {
                    Picker("Range", selection: $period) {
                        ForEach(periods) { Text(verbatim: $0.rawValue).tag($0) }
                    }
                    .pickerStyle(.segmented)
                }
                // Both stay in place, so touching a dot never moves the chart.
                ZStack(alignment: .topLeading) {
                    figures.opacity(selected == nil ? 1 : 0).accessibilityHidden(selected != nil)
                    if let selected { day(selected) }
                }
                if lift.dots.count >= fewest {
                    DotChart(
                        lift: lift, color: color, behind: behind, selected: $selected)
                }
            }
        }
    }

    private var figures: some View {
        FigureRow {
            ChartFigure(
                title: lift.measure.title, value: lift.now.map(lift.measure.number) ?? "\u{2013}",
                unit: lift.now.flatMap { lift.measure.unit($0) },
                detail: ChartFigure.text(lift.change, goesDown: lift.measure.lessIsBetter))
            ChartFigure(
                title: String(localized: "Frequency"), value: lift.frequency.value, unit: lift.frequency.unit,
                detail: Text(verbatim: lift.frequency.detail).foregroundStyle(Palette.ink2))
        }
    }

    private func day(_ dot: LiftDots.Dot) -> some View {
        ChartFigure(
            title: dot.date.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day().year()),
            value: lift.measure.number(dot.value), unit: lift.measure.unit(dot.value),
            detail: Text(verbatim: dot.sets).foregroundStyle(Palette.ink2))
    }
}
