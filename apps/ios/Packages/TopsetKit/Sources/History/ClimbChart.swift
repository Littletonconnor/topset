import Charts
import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// The climb toward the next milestone: the best estimate so far as a step
/// line that only moves at a PR, every session as a dot, time off shaded,
/// and the milestone as a dashed line on top. Drag to read any session.
struct ClimbChart: View {
    let figures: ExerciseHistory.Figures
    let milestone: Milestone
    @State private var selected: Date?

    private var steps: [ExerciseHistory.Step] { figures.steps }

    var body: some View {
        let picked = selected.flatMap { Self.nearest($0, in: steps) }
        let long = figures.isLong
        return Chart {
            ForEach(figures.gaps, id: \.start) { gap in
                RectangleMark(xStart: .value("Off from", gap.start), xEnd: .value("Off to", gap.end))
                    .foregroundStyle(Palette.fillControl)
                    .annotation(position: .overlay, alignment: .top) {
                        Text("Off").font(.caption2.weight(.semibold)).foregroundStyle(Palette.ink3).padding(.top, 4)
                    }
            }
            RuleMark(y: .value("Milestone", Self.shown(milestone.loadLb)))
                .foregroundStyle(Palette.accentText.opacity(0.6))
                .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [2, 4]))
                .annotation(position: .top, alignment: .leading) {
                    Text(verbatim: milestone.title).font(.caption2.weight(.semibold)).foregroundStyle(Palette.ink2)
                }
            ForEach(steps) { step in
                LineMark(
                    x: .value("Date", step.date), y: .value("Best", Self.shown(step.bestLb)),
                    series: .value("Line", "best")
                )
                .interpolationMethod(.stepEnd)
                .foregroundStyle(Palette.accentText)
                .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
            }
            ForEach(steps) { step in
                PointMark(x: .value("Date", step.date), y: .value("Est. 1RM", Self.shown(step.e1rmLb)))
                    .symbol { dot(step) }
            }
            if let picked {
                RuleMark(x: .value("Date", picked.date))
                    .foregroundStyle(Palette.ink3)
                    .annotation(position: .top, overflowResolution: .init(x: .fit, y: .disabled)) {
                        callout(picked)
                    }
            }
        }
        .chartXSelection(value: $selected)
        .chartYScale(domain: Self.domain(figures, milestone: milestone))
        .chartYAxis {
            AxisMarks(position: .trailing, values: .automatic(desiredCount: 4)) { _ in
                AxisGridLine().foregroundStyle(Palette.separator)
                AxisValueLabel().foregroundStyle(Palette.ink3)
            }
        }
        .chartXAxis {
            AxisMarks(values: long ? .stride(by: .month) : .automatic(desiredCount: 4)) { _ in
                AxisValueLabel(format: long ? .dateTime.month(.abbreviated) : .dateTime.day().month(.abbreviated))
                    .foregroundStyle(Palette.ink3)
            }
        }
        .frame(height: 180)
        .sensoryFeedback(.selection, trigger: picked?.date)
        .accessibilityElement()
        .accessibilityLabel(Text(verbatim: summary))
    }

    /// Room for every session, the best so far (which may come from before
    /// the window) and the milestone.
    static func domain(_ figures: ExerciseHistory.Figures, milestone: Milestone) -> ClosedRange<Double> {
        shown(figures.lowLb - 8)...shown(max(milestone.loadLb, figures.highLb) + 6)
    }

    /// The chart plots the lifter's unit, so its axis reads in it.
    static func shown(_ pounds: Double) -> Double { WeightUnit.current.fromPounds(pounds) }

    /// The session closest to a date, by binary search over the sorted steps.
    static func nearest(_ date: Date, in steps: [ExerciseHistory.Step]) -> ExerciseHistory.Step? {
        guard !steps.isEmpty else { return nil }
        var low = 0
        var high = steps.count - 1
        while low < high {
            let mid = (low + high) / 2
            if steps[mid].date < date { low = mid + 1 } else { high = mid }
        }
        guard low > 0 else { return steps[low] }
        let before = steps[low - 1]
        let after = steps[low]
        return date.timeIntervalSince(before.date) <= after.date.timeIntervalSince(date) ? before : after
    }

    /// Grey for a session, ringed for a new best, filled blue for the latest.
    @ViewBuilder
    private func dot(_ step: ExerciseHistory.Step) -> some View {
        if step.id == steps.last?.id {
            Circle().fill(Palette.accentText).frame(width: 12, height: 12)
                .overlay(Circle().stroke(Palette.surface1, lineWidth: 2))
        } else if step.isPR {
            Circle().strokeBorder(Palette.accentText, lineWidth: 2.5)
                .background(Circle().fill(Palette.surface1))
                .frame(width: 10, height: 10)
        } else {
            Circle().fill(Palette.ink3).frame(width: 6, height: 6)
        }
    }

    private func callout(_ step: ExerciseHistory.Step) -> some View {
        let set = figures.bestSets[step.id]
        let date = step.date.formatted(.dateTime.day().month(.abbreviated))
        let detail = [date, set].compactMap { $0 }.joined(separator: " · ")
        return VStack(spacing: 0) {
            Text(verbatim: "\(loadLabel(step.e1rmLb, whole: true))\(step.isPR ? " · PR" : "")")
                .font(.topsetFootnote.weight(.bold)).monospacedDigit()
            Text(verbatim: detail).font(.caption2).monospacedDigit()
        }
        .foregroundStyle(Palette.ink)
        .padding(.horizontal, Space.s2).padding(.vertical, Space.s1)
        .background(Palette.surface2, in: .rect(cornerRadius: Radius.sm))
    }

    private var summary: String {
        guard let first = steps.first, let last = steps.last else { return "" }
        let prs = steps.filter(\.isPR).count
        return "Best estimate climbed from \(loadText(first.bestLb)) to \(loadLabel(last.bestLb)), "
            + "\(prs) new best\(prs == 1 ? "" : "s"). Next milestone \(loadLabel(milestone.loadLb))."
    }
}
