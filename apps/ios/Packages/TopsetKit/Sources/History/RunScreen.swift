import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// One run or walk, read as it was when it finished: time largest, then
/// distance, then mile (or km) time, speed, heart rate, steps and climb small.
/// Under it, the records it still holds, each split when it brought them, then
/// who the lifter ran it with. One from Apple Health names the app that recorded it.
struct RunScreen: View {
    let run: RunSummary
    /// The records it still holds; empty for most.
    let records: [RunsAndWalksPage.Record]
    private let words = RunningWords()
    private let scale = DistanceUnit.long

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s4) {
                VStack(alignment: .leading, spacing: Space.s1) {
                    Text(verbatim: words.title(run.exerciseID))
                        .font(.topsetLargeTitle).foregroundStyle(Palette.ink)
                        .accessibilityAddTraits(.isHeader)
                    Text(verbatim: subtitle).font(.topsetCallout).foregroundStyle(Palette.ink2)
                }
                figures
                if !records.isEmpty {
                    HighlightRows(records.map { .init(title: $0.title, detail: $0.value, isRecord: true) })
                }
                if !run.splits.isEmpty { SplitBars(splits) }
                if !run.isWalk { RanWithCard(run: run) }
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s6)
        }
        .titleOnScroll(words.title(run.exerciseID), after: 48)
        .background(Palette.bg)
    }

    private var subtitle: String {
        let day = run.startedAt.formatted(.dateTime.weekday(.wide).month(.wide).day().hour().minute())
        guard let source = run.source else { return day }
        return "\(day) · \(source)"
    }

    private var figures: some View {
        RunFiguresCard(
            time: run.seconds.map(timeText), distance: String(format: "%.2f", scale.value(ofMetres: run.metres)),
            unit: words.unit.rawValue,
            figures: RunFigure.all(
                metres: run.metres, seconds: run.seconds, detail: run.detail, unit: words.unit
            )
            .map { RunCardFigure(label: $0.label, value: $0.value, unit: $0.unit, isHeart: $0.isHeart) })
    }

    /// Whether its fastest mile or km is still the lifter's best.
    private var holdsFastestSplit: Bool { records.contains(where: \.isSplit) }

    private var splits: [SplitBars.Row] {
        let splits = run.splits
        let bars = RunSplitBar.bars(splits.map(\.split), unit: words.unit)
        return zip(splits, bars).enumerated().map { index, row in
            SplitBars.Row(
                label: words.splitLabel(index, row.0.split), share: row.1.share,
                isBest: row.1.isFastest && holdsFastestSplit,
                time: timeText(row.0.split.seconds), heartRate: row.0.bpm.map { "\($0) bpm" })
        }
    }
}
