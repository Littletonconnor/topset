import Charts
import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// The exercise chart: e1RM, top set or tonnage over a period, scrubbed by
/// dragging, with a haptic tick on each point, and the metric and period
/// choices side by side below it. It sits inside the headline card.
struct ExerciseChart: View {
    let history: ExerciseHistory
    @Binding var metric: ExerciseHistory.Metric
    @Binding var period: ExerciseScreen.Period
    @State private var selected: Date?

    var body: some View {
        let points = history.points(metric, since: period.start())
        let picked = selected.flatMap { date in
            points.min { abs($0.date.timeIntervalSince(date)) < abs($1.date.timeIntervalSince(date)) }
        }
        return VStack(alignment: .leading, spacing: Space.s3) {
            plot(points, picked: picked)
                .chartXSelection(value: $selected)
                .chartYScale(domain: .automatic(includesZero: false))
                .chartYAxis {
                    AxisMarks(values: .automatic(desiredCount: 4)) { _ in
                        AxisGridLine().foregroundStyle(Palette.separator)
                    }
                }
                .chartXAxis {
                    AxisMarks(values: .stride(by: .month)) { _ in
                        AxisValueLabel(format: .dateTime.month(.abbreviated)).foregroundStyle(Palette.ink3)
                    }
                }
                .frame(height: 170)
                .overlay {
                    if points.count < 2 {
                        Text("Two sessions in this window draw a line.")
                            .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    }
                }
                .sensoryFeedback(.selection, trigger: picked?.date)
            HStack(spacing: Space.s2) {
                Picker("Chart", selection: $metric) {
                    Text("Est. 1RM").tag(ExerciseHistory.Metric.e1rm)
                    Text("Top set").tag(ExerciseHistory.Metric.topSet)
                    Text("Tonnage").tag(ExerciseHistory.Metric.tonnage)
                }
                .pickerStyle(.segmented)
                Picker("Period", selection: $period) {
                    ForEach(ExerciseScreen.Period.allCases) { Text(verbatim: $0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)
                .frame(width: 118)
            }
        }
    }

    private func plot(_ points: [ExerciseHistory.Point], picked: ExerciseHistory.Point?) -> some View {
        Chart {
            ForEach(points) { point in
                AreaMark(x: .value("Date", point.date), y: .value(axisLabel, point.value))
                    .foregroundStyle(
                        .linearGradient(
                            colors: [Palette.accentText.opacity(0.22), Palette.accentText.opacity(0)],
                            startPoint: .top, endPoint: .bottom)
                    )
                    .interpolationMethod(.monotone)
                LineMark(x: .value("Date", point.date), y: .value(axisLabel, point.value))
                    .foregroundStyle(Palette.accentText)
                    .lineStyle(StrokeStyle(lineWidth: 2.5, lineJoin: .round))
                    .interpolationMethod(.monotone)
                if points.count <= 30 {
                    PointMark(x: .value("Date", point.date), y: .value(axisLabel, point.value))
                        .symbol {
                            Circle()
                                .strokeBorder(Palette.accentText, lineWidth: 2)
                                .background(Circle().fill(Palette.surface1))
                                .frame(width: 8, height: 8)
                        }
                }
            }
            if let picked {
                RuleMark(x: .value("Date", picked.date))
                    .foregroundStyle(Palette.ink3)
                    .annotation(position: .top, overflowResolution: .init(x: .fit, y: .disabled)) {
                        callout(picked)
                    }
            }
        }
    }

    private func callout(_ picked: ExerciseHistory.Point) -> some View {
        VStack(spacing: 0) {
            Text(verbatim: "\(poundsText(picked.value.rounded())) lb")
                .font(.topsetFootnote.weight(.bold)).monospacedDigit()
            Text(verbatim: picked.date.formatted(.dateTime.day().month(.abbreviated)))
                .font(.caption2)
        }
        .foregroundStyle(Palette.ink)
        .padding(.horizontal, Space.s2).padding(.vertical, Space.s1)
        .background(Palette.surface2, in: .rect(cornerRadius: Radius.sm))
    }

    private var axisLabel: String {
        switch metric {
        case .e1rm: "Est. 1RM"
        case .topSet: "Top set"
        case .tonnage: "Tonnage"
        }
    }
}
