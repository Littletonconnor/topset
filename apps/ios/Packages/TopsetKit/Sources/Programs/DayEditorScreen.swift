import Contracts
import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// One day of a plan being built or edited. Tap an exercise to change its
/// sets, reps and weight; press and hold for everything else, in a sheet.
/// Change order uses the system's list reorder.
struct DayEditorScreen: View {
    @Bindable var draft: PlanDraft
    let dayKey: String
    /// nil inside a sheet, where another screen can't open on top.
    let onRoute: ((ProgramsRoute) -> Void)?

    @State private var editing: Prescription?
    @State private var options: Prescription?
    @State private var swapping: Prescription?
    @State private var adding = false
    @State private var reordering = false
    @State private var held = 0
    @State private var pending: (action: SlotOptionsSheet.Action, prescription: Prescription)?

    var body: some View {
        if let day = draft.day(dayKey) {
            content(day)
        } else {
            ContentUnavailableView("Day removed", systemImage: "calendar.badge.minus")
        }
    }

    private func content(_ day: ProgramDay) -> some View {
        List {
            nameSection(day)
            exercisesSection(day)
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .environment(\.editMode, .constant(reordering ? .active : .inactive))
        .navigationTitle(Text(verbatim: day.name))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if reordering {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { withAnimation { reordering = false } }
                }
            }
        }
        .sensoryFeedback(.impact(weight: .light), trigger: held)
        .sheet(item: $editing) { prescription in
            SlotEditorSheet(prescription: prescription, dayName: day.name) { draft.update($0) }
        }
        .sheet(item: $options, onDismiss: runPending) { prescription in
            SlotOptionsSheet(
                prescription: prescription,
                dayName: day.name,
                otherDays: draft.plan.days.filter { $0.dayKey != dayKey },
                next: draft.next(after: prescription.slotKey),
                canShowHistory: onRoute != nil,
                fromWeek: draft.fromWeek,
                weeks: draft.plan.weeks,
                onAction: { pending = ($0, prescription) }
            )
        }
        .sheet(item: $swapping) { prescription in
            ExerciseChooser(
                mode: .swap(replacing: prescription),
                suggestions: Catalog.alternatives(to: prescription.exerciseID)
            ) { picked in
                if let exercise = picked.first { draft.swap(prescription.slotKey, to: exercise) }
            }
        }
        .sheet(isPresented: $adding) {
            ExerciseChooser(mode: .add, suggestions: []) { draft.add($0, to: dayKey) }
        }
    }

    private func nameSection(_ day: ProgramDay) -> some View {
        Section {
            TextField("Name", text: name)
            Picker("Day", selection: weekday) {
                Text("Any day").tag(Weekday?.none)
                ForEach(Weekday.allCases, id: \.self) { Text(verbatim: $0.name).tag(Weekday?.some($0)) }
            }
        } header: {
            SectionLabel(verbatim: day.weekday?.name ?? "Any day", accent: true)
        }
    }

    private func exercisesSection(_ day: ProgramDay) -> some View {
        Section {
            ForEach(day.prescriptions) { prescription in
                SlotRow(prescription: prescription, pairedWith: partner(of: prescription, in: day))
                    .contentShape(.rect)
                    .onTapGesture { if !reordering { editing = prescription } }
                    .onLongPressGesture(minimumDuration: 0.4) {
                        guard !reordering else { return }
                        held += 1
                        options = prescription
                    }
                    .accessibilityAddTraits(.isButton)
                    .accessibilityAction(named: "Options") { options = prescription }
                    .listRowBackground(Palette.surface1)
            }
            .onMove { draft.move(in: dayKey, from: $0, to: $1) }
            if !reordering, day.prescriptions.count < 15 {
                Button("Add exercise", systemImage: "plus") { adding = true }
                    .foregroundStyle(Palette.accentText)
                    .listRowBackground(Palette.surface1)
            }
        } header: {
            Text(verbatim: day.prescriptions.isEmpty ? "Exercises" : PlanText.summary(day, defaultRest: rest))
        } footer: {
            Text(
                "Long-press an exercise to edit, swap, reorder or delete it. Warm-up sets are suggested when you start, not planned here."
            )
        }
    }

    private func runPending() {
        guard let pending else { return }
        self.pending = nil
        perform(pending.action, on: pending.prescription)
    }

    private func perform(_ action: SlotOptionsSheet.Action, on prescription: Prescription) {
        switch action {
        case .edit: editing = prescription
        case .swap: swapping = prescription
        case .move(let dayKey): withAnimation { draft.moveSlot(prescription.slotKey, toDay: dayKey) }
        case .reorder: withAnimation { reordering = true }
        case .superset: withAnimation { draft.toggleSuperset(prescription.slotKey) }
        case .history: onRoute?(.exercise(id: prescription.exerciseID))
        case .delete: withAnimation { draft.remove(prescription.slotKey) }
        }
    }

    private func partner(of prescription: Prescription, in day: ProgramDay) -> String? {
        guard let letter = prescription.superset else { return nil }
        return day.prescriptions.first { $0.superset == letter && $0.slotKey != prescription.slotKey }
            .map { Catalog.name($0.exerciseID) }
    }

    private func rest(_ exerciseID: String) -> Int { Catalog.defaultRest(exerciseID) }

    private var name: Binding<String> {
        Binding(get: { draft.day(dayKey)?.name ?? "" }, set: { draft.rename(dayKey, to: $0) })
    }

    private var weekday: Binding<Weekday?> {
        Binding(get: { draft.day(dayKey)?.weekday }, set: { draft.setWeekday(dayKey, $0) })
    }
}

/// An exercise in a plan: its drawing, name and prescription.
struct SlotRow: View {
    let prescription: Prescription
    var pairedWith: String?

    var body: some View {
        HStack(spacing: Space.s3) {
            ExerciseIcon(prescription.exerciseID, size: 40)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: Catalog.name(prescription.exerciseID))
                    .font(.topsetHeadline).foregroundStyle(Palette.ink)
                Text(verbatim: detail).font(.topsetFootnote).monospacedDigit().foregroundStyle(Palette.ink2)
                if let pairedWith {
                    Text(verbatim: "Superset with \(pairedWith)")
                        .font(.topsetFootnote).foregroundStyle(Palette.accentText)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, Space.s1)
        .accessibilityElement(children: .combine)
    }

    /// "3 × 6–8 · start 185 lb · rest 2:30".
    private var detail: String {
        var parts = [PlanText.setsAndReps(prescription)]
        if let load = PlanText.load(prescription) { parts.append("start \(load)") }
        let rest = prescription.restSeconds ?? Catalog.defaultRest(prescription.exerciseID)
        parts.append("rest \(PlanText.rest(rest))")
        return parts.joined(separator: " · ")
    }
}
