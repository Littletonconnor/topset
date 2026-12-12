import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// A new program's week: every day with every exercise, its sets and reps,
/// and where its first workout starts, so the whole program can be read
/// before accepting.
struct NewProgramSummary: View {
    let plan: ProgramSpec
    /// The AI that drafted it: "Claude".
    let author: String

    @Environment(\.modelContext) private var context

    var body: some View {
        let lastLb = lastLoads
        VStack(alignment: .leading, spacing: Space.s3) {
            Text("Each week").font(.topsetTitle3).foregroundStyle(Palette.ink).accessibilityAddTraits(.isHeader)
            VStack(spacing: Space.s2) {
                ForEach(plan.days) { day in
                    DraftDayCard(day: day, lastLb: lastLb)
                }
            }
            Text(verbatim: note)
                .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    /// Where the weights come from, in one line under the days.
    private var note: String {
        "Weights are where your first workout starts: your own recent sets where you have them, "
            + "otherwise \(author)’s pick. A lift with only an RPE starts where you choose on the day."
    }

    /// The next load your own sets give each exercise, which a workout
    /// pre-fills before the plan's.
    private var lastLoads: [String: Double] {
        var loads: [String: Double] = [:]
        for id in Set(plan.days.flatMap { $0.prescriptions.map(\.exerciseID) }) {
            if let lb = ExerciseStatsQuery.stats(for: id, in: context)?.nextLoadLb { loads[id] = lb }
        }
        return loads
    }
}

/// One day of a draft: its name and weekday, then each exercise with its
/// sets and reps and, under them, its starting weight.
private struct DraftDayCard: View {
    let day: ProgramDay
    let lastLb: [String: Double]

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            HStack(alignment: .firstTextBaseline) {
                Text(verbatim: day.name).font(.topsetTitle3).foregroundStyle(Palette.ink)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: Space.s2)
                if let weekday = day.weekday {
                    Text(verbatim: weekday.name).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
            }
            ForEach(day.prescriptions) { prescription in
                HStack(spacing: Space.s3) {
                    ExerciseIcon(prescription.exerciseID, size: 36)
                    Text(verbatim: Catalog.name(prescription.exerciseID))
                        .font(.topsetCallout).foregroundStyle(Palette.ink)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: Space.s2)
                    VStack(alignment: .trailing, spacing: 1) {
                        Text(verbatim: PlanText.setsAndReps(prescription))
                            .font(.system(.callout, design: .rounded, weight: .semibold))
                            .foregroundStyle(Palette.ink)
                        if let start = PlanText.start(prescription, lastLb: lastLb[prescription.exerciseID]) {
                            Text(verbatim: start)
                                .font(.system(.footnote, design: .rounded, weight: .medium))
                                .foregroundStyle(Palette.ink2)
                        }
                    }
                    .monospacedDigit()
                    .fixedSize()
                }
                .accessibilityElement(children: .combine)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Space.s4)
        .background(Palette.surface1, in: .rect(cornerRadius: Radius.xl))
    }
}
