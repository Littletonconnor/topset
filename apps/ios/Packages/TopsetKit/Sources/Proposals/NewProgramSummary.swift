import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// A new program's week and starting weights.
struct NewProgramSummary: View {
    let plan: ProgramSpec

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s6) {
            VStack(alignment: .leading, spacing: Space.s2) {
                SectionLabel(verbatim: "Each week\(deloadText)")
                VStack(spacing: Space.s2) {
                    ForEach(plan.days) { day in
                        DraftDayCard(day: day)
                    }
                }
            }
            if !starting.isEmpty {
                VStack(alignment: .leading, spacing: Space.s2) {
                    SectionLabel("Starting weights")
                    VStack(spacing: 0) {
                        ForEach(starting) { prescription in
                            HStack(spacing: Space.s3) {
                                ExerciseIcon(prescription.exerciseID, size: 32)
                                Text(verbatim: Catalog.name(prescription.exerciseID))
                                    .font(.topsetCallout).foregroundStyle(Palette.ink).lineLimit(1)
                                Spacer(minLength: Space.s2)
                                Text(verbatim: PlanText.line(prescription))
                                    .font(.topsetFootnote).monospacedDigit().foregroundStyle(Palette.ink2)
                            }
                            .padding(.horizontal, Space.s4)
                            .padding(.vertical, Space.s3)
                        }
                    }
                    .background(Palette.surface1, in: .rect(cornerRadius: Radius.lg))
                    Text("Picked from your recent sets. Change any of them before accepting.")
                        .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
            }
        }
    }

    private var deloadText: String {
        guard let weeks = plan.deload?.weeks, !weeks.isEmpty else { return "" }
        return " · \(PlanText.deload(plan.deload).lowercased()) is a deload"
    }

    /// The first loaded exercise of each day: the big lifts.
    private var starting: [Prescription] {
        plan.days.compactMap { day in day.prescriptions.first { $0.target.loadLb != nil } }
    }
}

/// One day of a draft: its weekday and name, then every exercise with its
/// sets and reps, so the whole week can be read before accepting.
private struct DraftDayCard: View {
    let day: ProgramDay

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            VStack(alignment: .leading, spacing: 2) {
                if let weekday = day.weekday {
                    Text(verbatim: weekday.name).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
                Text(verbatim: day.name).font(.topsetHeadline).foregroundStyle(Palette.ink)
            }
            ForEach(day.prescriptions) { prescription in
                HStack(spacing: Space.s3) {
                    ExerciseIcon(prescription.exerciseID, size: 32)
                    Text(verbatim: Catalog.name(prescription.exerciseID))
                        .font(.topsetCallout).foregroundStyle(Palette.ink).lineLimit(1)
                    Spacer(minLength: Space.s2)
                    Text(verbatim: PlanText.setsAndReps(prescription))
                        .font(.topsetFootnote).monospacedDigit().foregroundStyle(Palette.ink2)
                }
                .accessibilityElement(children: .combine)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Space.s4)
        .background(Palette.surface1, in: .rect(cornerRadius: Radius.lg))
    }
}
