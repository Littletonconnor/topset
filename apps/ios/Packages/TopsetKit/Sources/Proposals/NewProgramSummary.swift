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
    /// The next load your own sets give each exercise, read once in one
    /// fetch rather than on every render.
    @State private var lastLb: [String: Double] = [:]

    var body: some View {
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
        .task(id: exerciseIDs) {
            lastLb = ExerciseStatsQuery.nextLoads(for: exerciseIDs, in: context)
        }
    }

    private var exerciseIDs: Set<String> { Set(plan.days.flatMap { $0.prescriptions.map(\.exerciseID) }) }

    /// Where the weights come from, in one line under the days.
    private var note: String {
        "Starting weights come from your recent sets, "
            + "or \(author)’s pick for new lifts. A lift with no weight starts where you choose."
    }
}

/// One day of a draft: its name and weekday, then each exercise with its
/// sets and reps and, under them, its starting weight.
private struct DraftDayCard: View {
    let day: ProgramDay
    let lastLb: [String: Double]

    /// The weeks a program writes out, under the sets themselves when each has its own weight.
    private static func lines(_ prescription: Prescription) -> [String] {
        (prescription.isSetBySet ? [PlanText.setsAndReps(prescription)] : []) + PlanText.weekLines(prescription)
    }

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
                    VStack(alignment: .leading, spacing: 1) {
                        Text(verbatim: Catalog.name(prescription.exerciseID))
                            .font(.topsetCallout).foregroundStyle(Palette.ink)
                            .maxLines(2)
                        ForEach(Self.lines(prescription), id: \.self) { line in
                            DottedText(verbatim: line).font(.topsetFootnote).monospacedDigit().foregroundStyle(
                                Palette.ink2)
                        }
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: Space.s2)
                    VStack(alignment: .trailing, spacing: 1) {
                        if !prescription.isSetBySet {
                            Text(verbatim: PlanText.setsAndReps(prescription))
                                .font(.system(.callout, design: .rounded, weight: .semibold))
                                .foregroundStyle(Palette.ink)
                        }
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
        .cardSurface()
    }
}
