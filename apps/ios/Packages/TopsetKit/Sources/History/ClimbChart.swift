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
    let history: ExerciseHistory
    let steps: [ExerciseHistory.Step]
    let milestone: Milestone
    @State private var selected: Date?

    var body: some View {
        let picked = selected.flatMap { date in
            steps.min { abs($0.date.timeIntervalSince(date)) < abs($1.date.timeIntervalSince(date)) }
        }
        let gaps = ExerciseHistory.gaps(steps.map(\.date))
        let domain = Self.domain(steps, milestone: milestone)
        let span = (steps.last?.date ?? .now).timeIntervalSince(steps.first?.date ?? .now)
        let long = span > 60 * 86_400
        return Chart {
            ForEach(gaps, id: \.start) { gap in
                RectangleMark(xStart: .value("Off from", gap.start), xEnd: .value("Off to", gap.end))
                    .foregroundStyle(Palette.fillControl)
                    .annotation(position: .overlay, alignment: .top) {
                        Text("Off").font(.caption2.weight(.semibold)).foregroundStyle(Palette.ink3).padding(.top, 4)
                    }
            }
            RuleMark(y: .value("Milestone", milestone.loadLb))
                .foregroundStyle(Palette.accentText.opacity(0.6))
                .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [2, 4]))
                .annotation(position: .top, alignment: .leading) {
                    Text(verbatim: milestone.title).font(.caption2.weight(.semibold)).foregroundStyle(Palette.ink2)
                }
            ForEach(steps) { step in
                LineMark(x: .value("Date", step.date), y: .value("Best", step.bestLb), series: .value("Line", "best"))
                    .interpolationMethod(.stepEnd)
                    .foregroundStyle(Palette.accentText)
                    .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
            }
            ForEach(steps) { step in
                PointMark(x: .value("Date", step.date), y: .value("Est. 1RM", step.e1rmLb))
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
        .chartYScale(domain: domain)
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
    static func domain(_ steps: [ExerciseHistory.Step], milestone: Milestone) -> ClosedRange<Double> {
        let low = (steps.map(\.e1rmLb).min() ?? 0) - 8
        let high = max(milestone.loadLb, steps.map(\.bestLb).max() ?? 0) + 6
        return low...high
    }

    /// Grey for a session, ringed for a new best, filled volt for the latest.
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
        let set = history.sessions.first { $0.id == step.id }?.bestSetText
        let date = step.date.formatted(.dateTime.day().month(.abbreviated))
        let detail = [date, set].compactMap { $0 }.joined(separator: " · ")
        return VStack(spacing: 0) {
            Text(verbatim: "\(poundsText(step.e1rmLb.rounded())) lb\(step.isPR ? " · PR" : "")")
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
        return "Best estimate climbed from \(poundsText(first.bestLb)) to \(poundsText(last.bestLb)) lb, "
            + "\(prs) new best\(prs == 1 ? "" : "s"). Next milestone \(poundsText(milestone.loadLb)) lb."
    }
}
