import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// One run: the distance as the big number, then time, mile (or km) time and
/// heart rate, and each split when the run brought them, then who the lifter
/// ran it with. A run from Apple Health names the app that recorded it.
struct RunScreen: View {
    let run: RunSummary
    private let unit = RunUnit(.current)
    private let scale = DistanceUnit.long

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s4) {
                VStack(alignment: .leading, spacing: Space.s1) {
                    Text(verbatim: run.name).font(.topsetLargeTitle).foregroundStyle(Palette.ink)
                        .accessibilityAddTraits(.isHeader)
                    Text(verbatim: subtitle).font(.topsetCallout).foregroundStyle(Palette.ink2)
                }
                figures
                if !run.splits.isEmpty {
                    splitList(run.splits)
                }
                if !run.isWalk { RanWithCard(run: run) }
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s6)
        }
        .titleOnScroll(run.name, after: 48)
        .background(Palette.bg)
    }

    private var subtitle: String {
        let day = run.startedAt.formatted(.dateTime.weekday(.wide).day().month(.wide))
        guard let source = run.source else { return day }
        return "\(day) · \(source)"
    }

    private var figures: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            Text(verbatim: scale.text(run.metres)).numberStyle(.hero).foregroundStyle(Palette.ink)
            HStack(alignment: .top, spacing: Space.s4) {
                if let seconds = run.seconds {
                    StatFigure("Time", value: timeText(seconds))
                }
                if let pace = run.pace(unit) {
                    StatFigure(unit == .mi ? "Mile time" : "Km time", value: timeText(pace))
                }
                if let bpm = run.avgBpm {
                    StatFigure("Avg heart rate", value: "\(bpm) bpm", tint: Palette.dataHRV)
                }
                if let bpm = run.maxBpm {
                    StatFigure("Max", value: "\(bpm) bpm", tint: Palette.dataHRV)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Space.s4)
        .cardSurface()
    }

    private func splitList(_ splits: [(split: RunSplit, bpm: Int?)]) -> some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            Text("Splits").font(.topsetHeadline).foregroundStyle(Palette.ink)
            VStack(spacing: 0) {
                ForEach(Array(splits.enumerated()), id: \.offset) { index, row in
                    if index > 0 { Divider().overlay(Palette.separator).padding(.leading, Space.s4) }
                    HStack {
                        Text(verbatim: label(index, row.split)).foregroundStyle(Palette.ink)
                        Spacer()
                        if let bpm = row.bpm {
                            Text(verbatim: "\(bpm) bpm").foregroundStyle(Palette.dataHRV)
                        }
                        Text(verbatim: timeText(row.split.seconds)).foregroundStyle(Palette.ink)
                            .frame(minWidth: 56, alignment: .trailing)
                    }
                    .font(.topsetBody).monospacedDigit()
                    .padding(.horizontal, Space.s4)
                    .frame(minHeight: 44)
                    .accessibilityElement(children: .combine)
                }
            }
            .cardSurface()
        }
    }

    /// "Mile 3", or "Last 0.42 mi" for a shorter last split.
    private func label(_ index: Int, _ split: RunSplit) -> String {
        if split.metres < unit.metres * 0.99 { return String(localized: "Last \(scale.text(split.metres))") }
        return unit == .mi ? String(localized: "Mile \(index + 1)") : String(localized: "Km \(index + 1)")
    }
}
