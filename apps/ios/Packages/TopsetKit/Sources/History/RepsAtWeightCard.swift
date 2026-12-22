import Charts
import DesignSystem
import SwiftUI
import Training

/// Reps at your weights: pick one of the weights done most lately, then the
/// most reps at it, how that moved, and a line of every session at it.
struct RepsAtWeightCard: View {
    let reps: RepsAtWeight
    @State private var picked: Double?

    var body: some View {
        let load = picked ?? reps.defaultWeight
        let weight = reps.weights.first { $0.loadLb == load } ?? reps.weights.first
        VStack(alignment: .leading, spacing: Space.s1) {
            if reps.weights.count > 1 {
                Picker("Weight", selection: Binding(get: { load ?? 0 }, set: { picked = $0 })) {
                    ForEach(reps.weights) { Text(verbatim: loadLabel($0.loadLb)).tag($0.loadLb) }
                }
                .pickerStyle(.segmented)
                .padding(.bottom, Space.s3)
            }
            if let weight {
                VStack(alignment: .leading, spacing: 2) {
                    SectionLabel(verbatim: "Most reps at \(loadLabel(weight.loadLb))")
                    HStack(alignment: .firstTextBaseline, spacing: Space.s1) {
                        Text(verbatim: "\(weight.latest)")
                            .font(.system(.largeTitle, design: .rounded, weight: .bold)).monospacedDigit()
                            .foregroundStyle(Palette.ink)
                            .contentTransition(.numericText())
                        Text(weight.latest == 1 ? "rep" : "reps")
                            .font(.system(.title3, design: .rounded, weight: .semibold))
                            .foregroundStyle(Palette.ink2)
                    }
                    if let change = weight.changeText {
                        HStack(spacing: Space.s1) {
                            if change.up { Image(systemName: "arrow.up").font(.caption.weight(.bold)) }
                            Text(verbatim: change.text)
                        }
                        .font(.topsetCallout.weight(.semibold))
                        .foregroundStyle(change.up ? Palette.statusUp : Palette.ink2)
                    }
                }
                .accessibilityElement(children: .combine)
                if weight.points.count > 1 { chart(weight).padding(.top, Space.s2) }
            }
        }
        .padding(Space.s4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardSurface()
    }

    private func chart(_ weight: RepsAtWeight.Weight) -> some View {
        let most = weight.points.map(\.reps).max() ?? 1
        let ticks = ChartTicks.dates(in: (weight.points.first?.date ?? .now)...(weight.points.last?.date ?? .now))
        return Chart(weight.points) { point in
            LineMark(x: .value("Date", point.date), y: .value("Reps", point.reps))
                .foregroundStyle(Palette.statusUp)
                .lineStyle(StrokeStyle(lineWidth: 2.2, lineCap: .round, lineJoin: .round))
            PointMark(x: .value("Date", point.date), y: .value("Reps", point.reps))
                .foregroundStyle(Palette.statusUp)
                .symbolSize(point.id == weight.points.last?.id ? 70 : 30)
        }
        .chartYScale(domain: 0...max(most + 1, 5))
        .modifier(DateScale(dates: nil))
        .chartYAxis {
            AxisMarks(position: .trailing, values: .automatic(desiredCount: 4)) { _ in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [2, 3])).foregroundStyle(Palette.separator)
                AxisValueLabel(horizontalSpacing: Space.s2).foregroundStyle(Palette.ink2)
            }
        }
        .chartXAxis {
            AxisMarks(values: ticks) { _ in
                AxisValueLabel(format: .dateTime.month(.abbreviated)).foregroundStyle(Palette.ink2)
            }
        }
        .inFixedShape()
        .frame(height: 160)
        .accessibilityLabel(Text(verbatim: "Most reps at \(loadLabel(weight.loadLb)), each workout"))
        .accessibilityValue(Text(verbatim: weight.points.map { "\($0.reps)" }.formatted(.list(type: .and))))
    }
}
