import Charts
import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// The exercise chart: e1RM, top set or tonnage over a period, scrubbed by
/// dragging, with a haptic tick on each point.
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
            Picker("Chart", selection: $metric) {
                Text("Est. 1RM").tag(ExerciseHistory.Metric.e1rm)
                Text("Top set").tag(ExerciseHistory.Metric.topSet)
                Text("Tonnage").tag(ExerciseHistory.Metric.tonnage)
            }
            .pickerStyle(.segmented)
            plot(points, picked: picked)
                .chartXSelection(value: $selected)
                .chartYScale(domain: .automatic(includesZero: false))
                .frame(height: 200)
                .overlay {
                    if points.count < 2 {
                        Text("Two sessions in this window draw a line.")
                            .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    }
                }
                .sensoryFeedback(.selection, trigger: picked?.date)
            Picker("Period", selection: $period) {
                ForEach(ExerciseScreen.Period.allCases) { Text(verbatim: $0.rawValue).tag($0) }
            }
            .pickerStyle(.segmented)
        }
        .padding(Space.s4)
        .background(Palette.surface1, in: .rect(cornerRadius: Radius.lg))
    }

    private func plot(_ points: [ExerciseHistory.Point], picked: ExerciseHistory.Point?) -> some View {
        Chart {
            ForEach(points) { point in
                LineMark(x: .value("Date", point.date), y: .value(axisLabel, point.value))
                    .foregroundStyle(Palette.accentText)
                    .interpolationMethod(.monotone)
                PointMark(x: .value("Date", point.date), y: .value(axisLabel, point.value))
                    .foregroundStyle(Palette.accentText)
                    .symbolSize(points.count > 30 ? 0 : 24)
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
