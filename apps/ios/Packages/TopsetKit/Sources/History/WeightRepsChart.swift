import Charts
import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// Weight and reps on one time line, as two small charts with their own
/// scales: the heaviest working load as a step line, and each session's
/// reps stacked one block per set. Reps climb at a weight, then the weight
/// steps up and they start again. Sessions sit evenly spaced so every set
/// block is wide enough to see.
struct WeightRepsChart: View {
    let work: [ExerciseHistory.Work]
    @State private var selected: Double?

    var body: some View {
        let picked = selected.map { min(max(Int($0.rounded()), 0), work.count - 1) } ?? (work.count - 1)
        VStack(alignment: .leading, spacing: Space.s2) {
            Text(verbatim: "Weight, \(WeightUnit.current.symbol)").font(.topsetFootnote).foregroundStyle(Palette.ink2)
            weight(picked)
            Text("Reps, one block per set").font(.topsetFootnote).foregroundStyle(Palette.ink2)
                .padding(.top, Space.s1)
            reps(picked)
        }
        .sensoryFeedback(.selection, trigger: picked)
    }

    private func weight(_ picked: Int) -> some View {
        let unit = WeightUnit.current
        let loads = work.map { unit.fromPounds($0.topLoadLb) }
        let pad = unit.fromPounds(10)
        let low = (loads.min() ?? 0) - pad
        let high = (loads.max() ?? 0) + pad
        return Chart {
            ForEach(Array(work.enumerated()), id: \.element.id) { index, session in
                LineMark(x: .value("Session", Double(index)), y: .value("Weight", unit.fromPounds(session.topLoadLb)))
                    .interpolationMethod(.stepCenter)
                    .foregroundStyle(Palette.accentText)
                    .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
                if index == 0 || session.topLoadLb != work[index - 1].topLoadLb {
                    PointMark(
                        x: .value("Session", Double(index)), y: .value("Weight", unit.fromPounds(session.topLoadLb))
                    )
                    .symbolSize(0)
                    .annotation(position: .top, alignment: .leading, spacing: 4) {
                        Text(verbatim: loadText(session.topLoadLb))
                            .font(.caption2.weight(.bold)).monospacedDigit()
                            .foregroundStyle(index == work.count - 1 ? Palette.accentText : Palette.ink2)
                    }
                }
            }
        }
        .chartXScale(domain: -0.5...(Double(work.count) - 0.5))
        .chartYScale(domain: low...high)
        .chartXAxis(.hidden)
        .chartYAxis {
            AxisMarks(position: .trailing, values: .automatic(desiredCount: 3)) { _ in
                AxisGridLine().foregroundStyle(Palette.separator)
                AxisValueLabel().foregroundStyle(Palette.ink2)
            }
        }
        .frame(height: 110)
        .accessibilityElement()
        .accessibilityLabel(Text(verbatim: weightSummary))
    }

    private func reps(_ picked: Int) -> some View {
        let most = work.map(\.totalReps).max() ?? 0
        return Chart {
            ForEach(Array(work.enumerated()), id: \.element.id) { index, session in
                repBlocks(session, at: index, picked: index == picked)
            }
            if work.indices.contains(picked) {
                pickedLabel(picked)
            }
        }
        .chartXScale(domain: -0.5...(Double(work.count) - 0.5))
        .chartYScale(domain: 0...Double(max(most + most / 3, 6)))
        .chartXSelection(value: $selected)
        .chartXAxis(.hidden)
        .chartYAxis {
            AxisMarks(position: .trailing, values: .automatic(desiredCount: 3)) { _ in
                AxisGridLine().foregroundStyle(Palette.separator)
                AxisValueLabel().foregroundStyle(Palette.ink2)
            }
        }
        .frame(height: 96)
        .accessibilityElement()
        .accessibilityLabel(Text(verbatim: repsSummary))
    }

    // The reps chart's marks, each in its own typed function: inside the one Chart builder they took the
    // type checker about two seconds.
    @ChartContentBuilder
    private func repBlocks(_ session: ExerciseHistory.Work, at index: Int, picked: Bool) -> some ChartContent {
        ForEach(Self.blocks(session.reps)) { (block: Block) in
            RectangleMark(
                x: .value("Session", Double(index)),
                yStart: .value("Reps", block.start),
                yEnd: .value("Reps", block.end),
                width: .ratio(0.62)
            )
            .foregroundStyle(picked ? Palette.accentText : Palette.ink3)
            .cornerRadius(2)
        }
    }

    private func pickedLabel(_ picked: Int) -> some ChartContent {
        RuleMark(x: .value("Session", Double(picked)))
            .foregroundStyle(.clear)
            .annotation(position: .top, overflowResolution: .init(x: .fit, y: .fit)) {
                Text(verbatim: Self.label(work[picked]))
                    .font(.caption2.weight(.bold)).monospacedDigit()
                    .foregroundStyle(Palette.ink)
                    .padding(.horizontal, Space.s2).padding(.vertical, 3)
                    .background(Palette.surface2, in: .capsule)
            }
    }

    /// One block per set, stacked, with a small gap above each so sets read apart.
    static func blocks(_ reps: [Int]) -> [Block] {
        var total = 0.0
        return reps.map { count in
            defer { total += Double(count) }
            return Block(start: total, end: total + Double(count) - min(0.35, Double(count) / 3))
        }
    }

    struct Block: Hashable, Identifiable {
        let start: Double
        let end: Double
        var id: Double { start }
    }

    /// "Dec 12 · 250 × 5, 5, 4, 4".
    static func label(_ session: ExerciseHistory.Work) -> String {
        "\(session.date.formatted(.dateTime.day().month(.abbreviated))) · "
            + "\(loadText(session.topLoadLb)) × \(session.reps.map(String.init).joined(separator: ", "))"
    }

    private var weightSummary: String {
        guard let first = work.first, let last = work.last else { return "" }
        return "Working weight from \(loadText(first.topLoadLb)) to \(loadLabel(last.topLoadLb))."
    }

    private var repsSummary: String {
        guard let last = work.last else { return "" }
        return "Last session \(last.totalReps) reps over \(last.reps.count) sets."
    }
}
