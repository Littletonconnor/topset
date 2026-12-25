import Contracts
import DesignSystem
import Store
import SwiftUI
import Training

/// Supersets in a program day, made and edited with the same sheet as the
/// live workout: the lifts in order, more lifts for a giant set, and the
/// rest after each round, which the last lift keeps.
extension DayEditorScreen {
    typealias SupersetForm = SupersetSheet<ExerciseChooser>

    /// Exercises on the day, on their own, that can join a superset with `slots`.
    func candidates(in day: ProgramDay, besides slots: [Prescription]) -> [Prescription] {
        let chosen = Set(slots.map(\.slotKey))
        return day.prescriptions.filter { $0.superset == nil && !chosen.contains($0.slotKey) }
    }

    /// Superset with… on an exercise on its own (with the next one on its
    /// own, else the first), or Edit superset on one.
    func supersetSheet(_ prescription: Prescription, in day: ProgramDay) -> some View {
        let editing = prescription.superset != nil
        let previous = editing ? draft.supersetSlots(of: prescription.slotKey) : []
        let others = candidates(in: day, besides: [prescription])
        let index = day.prescriptions.firstIndex { $0.slotKey == prescription.slotKey } ?? 0
        let after = day.prescriptions.dropFirst(index + 1).first { $0.superset == nil }
        let partner = after ?? others.first
        let slots = editing ? previous : [prescription] + (partner.map { [$0] } ?? [])
        let rest = slots.last.map { $0.restSeconds ?? Catalog.defaultRest($0.exerciseID) }
        return SupersetForm(
            lifts: slots.map(Self.sheetLift),
            isEditing: editing,
            candidates: candidates(in: day, besides: slots).map(Self.sheetLift),
            restSeconds: rest ?? RestSetting.current.accessory,
            canReachProgram: false,
            restText: { PlanText.rest($0) },
            allExercises: { add in
                ExerciseChooser(mode: .add, suggestions: []) { picked in
                    draft.add(picked, to: dayKey).map(Self.sheetLift).forEach(add)
                }
            },
            onDone: { choice in
                let last = day.prescriptions.first { $0.slotKey == choice.lifts.last?.id }
                let usual = last.map { Catalog.defaultRest($0.exerciseID) } ?? choice.restSeconds
                let own = RestSetting.own(choice.restSeconds, was: slots.last?.restSeconds, usual: usual)
                Motion.animate(.layout) {
                    draft.arrangeSuperset(
                        choice.lifts.map(\.id), previous: previous.map(\.slotKey), restSeconds: own)
                }
            },
            onUngroup: { _ in Motion.animate(.layout) { draft.ungroup(prescription.slotKey) } }
        )
    }

    /// An exercise as the superset sheet shows it.
    static func sheetLift(_ prescription: Prescription) -> SupersetForm.Lift {
        .init(
            id: prescription.slotKey, exerciseID: prescription.exerciseID, name: Catalog.name(prescription.exerciseID),
            detail: PlanText.line(prescription))
    }

    /// "Lateral Raise", or "Lateral Raise and Face Pull" in a giant set.
    func partner(of prescription: Prescription, in day: ProgramDay) -> String? {
        guard let letter = prescription.superset else { return nil }
        let others = day.prescriptions.filter { $0.superset == letter && $0.slotKey != prescription.slotKey }
        return others.isEmpty ? nil : others.map { Catalog.name($0.exerciseID) }.joined(separator: " and ")
    }
}
