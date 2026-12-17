import Charts
import DesignSystem
import SwiftUI
import Training

/// The strength curve: reps across, weight up. Green is only ever yours: the
/// dots joined are the heaviest weight at each rep count, and the green ring
/// at 1 rep is the est. max, labelled. Grey is context: the dashed line is
/// what the est. max expects at each count, the dots are the sets of the
/// last three months (bigger where there were more), and the solid line with
/// rings is the bests as of the point picked. Gold is only the next record,
/// the same gold as the trophy under the chart. Today's set is a dark dot
/// labelled where it sits. Every rep label sits centred under its count.
struct StrengthCurveChart: View {
    let curve: StrengthCurve
    var then: StrengthCurve.Then?
    var today: StrengthCurve.Point?

    var body: some View {
        let unit = WeightUnit.current
        let low = min(curve.range.lowerBound, (today?.loadLb ?? .infinity) - 5)
        let high = max(curve.range.upperBound, (today?.loadLb ?? 0) + 10)
        let domain = unit.fromPounds(low)...unit.fromPounds(high)
        return Chart {
            ForEach(curve.cloud) { cloud in
                PointMark(x: .value("Reps", cloud.reps), y: .value("Weight", unit.fromPounds(cloud.loadLb)))
                    .foregroundStyle(Palette.ink3.opacity(0.3))
                    .symbolSize(Double(min(24 + cloud.sets * 14, 150)))
            }
            ForEach(curve.predicted) { point in
                LineMark(
                    x: .value("Reps", point.reps), y: .value("Weight", unit.fromPounds(point.loadLb)),
                    series: .value("Line", "Predicted")
                )
                .interpolationMethod(.catmullRom)
                .foregroundStyle(Palette.ink3.opacity(0.7))
                .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [4, 4]))
            }
            if let then {
                ForEach(then.points) { point in
                    LineMark(
                        x: .value("Reps", point.reps), y: .value("Weight", unit.fromPounds(point.loadLb)),
                        series: .value("Line", "Then")
                    )
                    .foregroundStyle(Palette.ink3)
                    .lineStyle(StrokeStyle(lineWidth: 1.5))
                    PointMark(x: .value("Reps", point.reps), y: .value("Weight", unit.fromPounds(point.loadLb)))
                        .symbol { Circle().strokeBorder(Palette.ink3, lineWidth: 1.5).frame(width: 8, height: 8) }
                }
            }
            ForEach(curve.bests) { point in
                LineMark(
                    x: .value("Reps", point.reps), y: .value("Weight", unit.fromPounds(point.loadLb)),
                    series: .value("Line", "Now")
                )
                .foregroundStyle(Palette.statusUp)
                .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
                PointMark(x: .value("Reps", point.reps), y: .value("Weight", unit.fromPounds(point.loadLb)))
                    .foregroundStyle(Palette.statusUp)
                    .symbolSize(60)
            }
            marks(unit)
        }
        // Padding keeps the est. max ring and the 10-rep dots off the edges.
        .chartXScale(
            domain: StrengthCurve.reps.lowerBound...StrengthCurve.reps.upperBound,
            range: .plotDimension(padding: Space.s3)
        )
        .chartYScale(domain: domain, range: .plotDimension(padding: Space.s3))
        .chartXAxis {
            AxisMarks(values: Array(StrengthCurve.reps)) { _ in
                AxisValueLabel(anchor: .top).foregroundStyle(Palette.ink3)
            }
        }
        .chartYAxis {
            AxisMarks(position: .trailing, values: .automatic(desiredCount: 4)) { _ in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [2, 3])).foregroundStyle(Palette.separator)
                AxisValueLabel().foregroundStyle(Palette.ink3)
            }
        }
        .chartLegend(.hidden)
        .frame(height: 220)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Best weight at each rep count"))
        .accessibilityValue(Text(verbatim: curve.spoken))
    }

    @ChartContentBuilder
    private func marks(_ unit: WeightUnit) -> some ChartContent {
        if let max = curve.estMaxLb, let text = curve.estMaxText {
            PointMark(x: .value("Reps", 1), y: .value("Weight", unit.fromPounds(max)))
                .symbol { Circle().strokeBorder(Palette.statusUp, lineWidth: 2.5).frame(width: 11, height: 11) }
                .annotation(position: .trailing, alignment: .leading, spacing: Space.s1) {
                    Text(verbatim: text).font(.caption.weight(.semibold)).foregroundStyle(Palette.ink)
                }
        }
        if today == nil, let next = curve.next {
            PointMark(x: .value("Reps", next.reps), y: .value("Weight", unit.fromPounds(next.loadLb)))
                .symbol {
                    Circle().strokeBorder(Palette.record, style: StrokeStyle(lineWidth: 2, dash: [3, 2]))
                        .frame(width: 13, height: 13)
                }
        }
        if let today {
            PointMark(x: .value("Reps", today.reps), y: .value("Weight", unit.fromPounds(today.loadLb)))
                .foregroundStyle(Palette.ink)
                .symbolSize(110)
                .annotation(position: .top, spacing: Space.s1) {
                    Text("Today").font(.caption.weight(.semibold)).foregroundStyle(Palette.ink)
                }
        }
    }
}
