import Contracts
import DesignSystem
import Store
import SwiftUI
import Training

/// What Topset tracked, once the run or walk ends. It is already saved: the
/// distance big, then time, mile (or km) time, heart rate and climb when there
/// were any, and each split.
public struct RunSummaryScreen: View {
    let entry: RunEntry
    let onDone: () -> Void
    private let unit = RunUnit(.current)
    private let scale = DistanceUnit.long

    public init(entry: RunEntry, onDone: @escaping () -> Void) {
        self.entry = entry
        self.onDone = onDone
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s4) {
                VStack(alignment: .leading, spacing: Space.s1) {
                    Text(verbatim: title).font(.topsetLargeTitle).foregroundStyle(Palette.ink)
                        .accessibilityAddTraits(.isHeader)
                    Text(
                        verbatim: entry.startedAt.formatted(.dateTime.weekday(.wide).month(.wide).day().hour().minute())
                    )
                    .font(.topsetCallout).foregroundStyle(Palette.ink2)
                }
                figures
                if let splits = entry.detail?.splits, !splits.isEmpty {
                    splitList(splits)
                }
            }
            .padding(.horizontal, Space.s4)
            .padding(.top, Space.s4)
            .padding(.bottom, Space.s6)
        }
        .background(Palette.bg)
        .safeAreaBar(edge: .bottom) {
            PrimaryButton("Done", action: onDone)
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s2)
        }
        .cueOnAppear(.workoutDone)
    }

    private var title: String {
        let walking = RunExercises.isWalk(entry.exerciseID)
        let treadmill = entry.exerciseID != RunExercises.outdoor && entry.exerciseID != RunExercises.walk
        switch (walking, treadmill) {
        case (false, false): return String(localized: "Outdoor run")
        case (false, true): return String(localized: "Treadmill run")
        case (true, false): return String(localized: "Outdoor walk")
        case (true, true): return String(localized: "Treadmill walk")
        }
    }

    private var figures: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            Text(verbatim: scale.text(entry.metres)).numberStyle(.hero).foregroundStyle(Palette.ink)
            Grid(alignment: .leading, horizontalSpacing: Space.s4, verticalSpacing: Space.s3) {
                GridRow {
                    StatFigure("Time", value: timeText(entry.seconds))
                    if let pace = RunRecords.pace(metres: entry.metres, seconds: entry.seconds, unit: unit) {
                        StatFigure(unit == .mi ? "Mile time" : "Km time", value: timeText(pace))
                    }
                }
                if entry.detail?.avgBpm != nil || entry.detail?.elevationGainM != nil {
                    GridRow {
                        if let bpm = entry.detail?.avgBpm {
                            StatFigure("Avg heart rate", value: "\(bpm) bpm")
                        }
                        if let climb = entry.detail?.elevationGainM {
                            StatFigure("Climb", value: climbText(climb))
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Space.s4)
        .cardSurface()
    }

    private func splitList(_ splits: [RunDetailRecord.Split]) -> some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            Text("Splits").font(.topsetHeadline).foregroundStyle(Palette.ink)
            VStack(spacing: 0) {
                ForEach(Array(splits.enumerated()), id: \.offset) { index, split in
                    if index > 0 { Divider().overlay(Palette.separator).padding(.leading, Space.s4) }
                    HStack {
                        Text(verbatim: label(index, split)).foregroundStyle(Palette.ink)
                        Spacer()
                        if let bpm = split.avgBpm {
                            Text(verbatim: "\(bpm) bpm").foregroundStyle(Palette.ink2)
                        }
                        Text(verbatim: timeText(Double(split.seconds))).foregroundStyle(Palette.ink)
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

    /// Feet for a lifter on pounds, metres on kilograms.
    private func climbText(_ metres: Double) -> String {
        unit == .mi ? "\(Int((metres / 0.3048).rounded())) ft" : "\(Int(metres.rounded())) m"
    }

    /// "Mile 3", or "Last 0.42 mi" for a shorter last split.
    private func label(_ index: Int, _ split: RunDetailRecord.Split) -> String {
        if split.meters < unit.metres * 0.99 { return String(localized: "Last \(scale.text(split.meters))") }
        return unit == .mi ? String(localized: "Mile \(index + 1)") : String(localized: "Km \(index + 1)")
    }
}
