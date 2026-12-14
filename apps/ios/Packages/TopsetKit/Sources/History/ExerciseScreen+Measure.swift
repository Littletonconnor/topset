import Charts
import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// A hold, carry or piece of cardio charts its own best instead of an
/// estimated 1RM: the longest hold, the heaviest carry, the farthest piece,
/// with cardio's best pace under it.
extension ExerciseScreen {
    var measureBest: MeasureBest? { exercise.flatMap { MeasureBest($0.tracking) } }

    var scale: DistanceUnit { exercise?.scale ?? .short }

    /// Reads only what loading worked out (`figures`, `history.bestPace`),
    /// so drawing does no scans or formatting.
    func measureCard(_ history: ExerciseHistory, best: MeasureBest) -> some View {
        let points = figures.measurePoints
        return VStack(alignment: .leading, spacing: Space.s3) {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: best.title).font(.topsetFootnote.weight(.semibold)).foregroundStyle(Palette.ink2)
                if let last = points.last {
                    Text(verbatim: best.text(last.value, scale: scale))
                        .numberStyle(.hero).fontDesign(.rounded).foregroundStyle(Palette.ink)
                }
                if let change = figures.measureChange {
                    Text(verbatim: change).font(.topsetFootnote.weight(.semibold)).foregroundStyle(Palette.accentText)
                }
                if let pace = history.bestPace {
                    Text(verbatim: "Best pace \(pace)").font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
            }
            .accessibilityElement(children: .combine)
            if points.count >= 2 {
                measureChart(points, best: best)
            } else if points.isEmpty {
                Text("No sessions in this window. Pick a longer one.")
                    .font(.topsetCallout).foregroundStyle(Palette.ink2)
            } else {
                Text("Your chart starts next session.").font(.topsetCallout).foregroundStyle(Palette.ink)
            }
            Picker("Period", selection: $period) {
                ForEach(Period.allCases) { Text(verbatim: $0.rawValue).tag($0) }
            }
            .pickerStyle(.segmented)
        }
        .padding(Space.s4)
        .cardSurface()
    }

    private func measureChart(_ points: [ExerciseHistory.Point], best: MeasureBest) -> some View {
        Chart(points) { point in
            LineMark(x: .value("Date", point.date), y: .value(best.title, point.value))
                .foregroundStyle(Palette.accent)
            PointMark(x: .value("Date", point.date), y: .value(best.title, point.value))
                .foregroundStyle(Palette.accent)
        }
        .chartYAxis {
            AxisMarks { value in
                AxisGridLine()
                AxisValueLabel {
                    if let number = value.as(Double.self) { Text(verbatim: best.text(number, scale: scale)) }
                }
            }
        }
        .frame(height: 180)
        .accessibilityLabel(Text(verbatim: best.title))
    }
}
