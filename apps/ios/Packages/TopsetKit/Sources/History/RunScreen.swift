import Contracts
import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// One run or walk, in the order it read when it finished: time largest, then
/// distance, then mile (or km) time, heart rate and climb small. Under it, how
/// far it went beside the last few, each split when it brought them, then who
/// the lifter ran it with. One from Apple Health names the app that recorded it.
struct RunScreen: View {
    let run: RunSummary
    /// Every run, or every walk, to stand it beside.
    var others: [RunSummary] = []
    private let words = RunningWords()
    private let scale = DistanceUnit.long

    var body: some View {
        let beside = RecentRunsCard.beside(run, in: others)
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s4) {
                VStack(alignment: .leading, spacing: Space.s1) {
                    Text(verbatim: words.title(run.exerciseID))
                        .font(.topsetLargeTitle).foregroundStyle(Palette.ink)
                        .accessibilityAddTraits(.isHeader)
                    Text(verbatim: subtitle).font(.topsetCallout).foregroundStyle(Palette.ink2)
                }
                figures
                if !beside.isEmpty { RecentRunsCard(runs: beside, current: run) }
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
        let day = run.startedAt.formatted(.dateTime.weekday(.wide).month(.wide).day())
        guard let source = run.source else { return day }
        return "\(day) · \(source)"
    }

    private var figures: some View {
        Card {
            VStack(alignment: .leading, spacing: 0) {
                if let seconds = run.seconds {
                    Text(verbatim: timeText(seconds)).runFigure(lead: true).foregroundStyle(Palette.ink)
                        .accessibilityLabel(Text("Time"))
                        .accessibilityValue(Text(verbatim: timeText(seconds)))
                }
                HStack(alignment: .firstTextBaseline, spacing: Space.s1) {
                    Text(verbatim: String(format: "%.2f", scale.value(ofMetres: run.metres)))
                        .runFigure(lead: run.seconds == nil).foregroundStyle(Palette.ink)
                    Text(verbatim: words.unit.rawValue).font(.topsetTitle3).foregroundStyle(Palette.ink2)
                }
                .accessibilityElement(children: .combine)
                if hasSmallFigures {
                    Divider().overlay(Palette.separator).padding(.vertical, Space.s3)
                    smallFigures
                }
            }
        }
    }

    private var hasSmallFigures: Bool {
        run.pace(words.unit) != nil || run.avgBpm != nil || run.maxBpm != nil || run.detail?.elevationGainM != nil
    }

    private var smallFigures: some View {
        LazyVGrid(
            columns: Array(
                repeating: GridItem(.flexible(), spacing: Space.s4, alignment: .topLeading), count: 2),
            alignment: .leading, spacing: Space.s3
        ) {
            if let pace = run.pace(words.unit) {
                StatFigure(words.unit == .mi ? "Mile time" : "Km time", value: timeText(pace))
            }
            if let climb = run.detail?.elevationGainM.map(words.climb) {
                StatFigure("Climb", value: climb.value, unit: climb.unit)
            }
            if let bpm = run.avgBpm {
                StatFigure("Avg heart rate", value: "\(bpm)", unit: "bpm", tint: Palette.dataHRV)
            }
            if let bpm = run.maxBpm {
                StatFigure("Max heart rate", value: "\(bpm)", unit: "bpm", tint: Palette.dataHRV)
            }
        }
    }

    private var splits: [SplitBars.Row] {
        let splits = run.splits
        let bars = RunSplitBar.bars(splits.map(\.split), unit: words.unit)
        return zip(splits, bars).enumerated().map { index, row in
            SplitBars.Row(
                label: words.splitLabel(index, row.0.split), share: row.1.share, isFastest: row.1.isFastest,
                time: timeText(row.0.split.seconds), heartRate: row.0.bpm.map { "\($0) bpm" })
        }
    }
}
