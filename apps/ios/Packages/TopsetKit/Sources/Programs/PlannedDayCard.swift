import Contracts
import DesignSystem
import Foundation
import Store
import SwiftUI

/// One day in the selected week: its date, name and exercises.
struct PlannedDayCard: View {
    let day: ProgramDay
    let date: Date?
    let done: Bool
    let deload: PlanDeload?
    let onExercise: (String) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    if let date {
                        Text(verbatim: date.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated)))
                            .font(.topsetFootnote).foregroundStyle(isToday ? Palette.accentText : Palette.ink2)
                    }
                    Text(verbatim: day.name).font(.topsetHeadline).foregroundStyle(Palette.ink)
                }
                Spacer()
                if done {
                    Label("Done", systemImage: "checkmark")
                        .font(.topsetFootnote.weight(.semibold))
                        .foregroundStyle(Palette.ready)
                } else if isToday {
                    Text("Today").font(.topsetFootnote.weight(.semibold)).foregroundStyle(Palette.accentText)
                }
            }
            ForEach(day.prescriptions) { prescription in
                Button {
                    onExercise(prescription.exerciseID)
                } label: {
                    HStack(spacing: Space.s3) {
                        ExerciseIcon(prescription.exerciseID, size: 32)
                        Text(verbatim: Catalog.name(prescription.exerciseID))
                            .font(.topsetCallout).foregroundStyle(Palette.ink)
                            .lineLimit(1)
                        Spacer(minLength: Space.s2)
                        Text(verbatim: setsText(prescription))
                            .font(.topsetFootnote).monospacedDigit().foregroundStyle(Palette.ink2)
                    }
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(Space.s4)
        .background(Palette.surface1, in: .rect(cornerRadius: Radius.lg))
        .opacity(done ? 0.7 : 1)
    }

    private var isToday: Bool {
        date.map { Calendar.current.isDateInToday($0) } ?? false
    }

    /// The deload takes sets off: "2 × 6–8" in a deload week.
    private func setsText(_ prescription: Prescription) -> String {
        guard let deload else { return PlanText.setsAndReps(prescription) }
        var lighter = prescription
        lighter.sets = max(1, prescription.sets + deload.setsDelta)
        return PlanText.setsAndReps(lighter)
    }
}
