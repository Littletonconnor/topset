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
    /// The running program, when this day can also change for this week only.
    var thisWeek: Program?

    @State private var editing: Prescription?
    @State private var options: Prescription?
    @State private var swapping: SwapRequest?
    @State private var adjusting: Prescription?
    @State private var adding = false
    @State private var reordering = false
    @State private var held = 0
    @State private var pending: (action: SlotOptionsSheet.Action, prescription: Prescription)?

    var body: some View {
        if let day = draft.day(dayKey) {
            content(day)
        } else {
            ContentUnavailableView("Day removed", glyph: "calendar.badge.minus")
        }
    }

    private func content(_ day: ProgramDay) -> some View {
        List {
            nameSection
            exercisesSection(day)
            if let changes = weekChanges, !changes.isEmpty {
                Section(label: "This week only") {
                    ForEach(changes, id: \.self) { Text(verbatim: $0).font(.topsetFootnote) }
                        .listRowBackground(Palette.surface1)
                }
            }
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
                    Button("Done") { Motion.animate(.layout) { reordering = false } }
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
                otherDays: draft.plan.days.filter { $0.dayKey != dayKey },
                next: draft.next(after: prescription.slotKey),
                canShowHistory: onRoute != nil,
                fromWeek: draft.fromWeek,
                weeks: draft.plan.weeks,
                week: week(containing: prescription),
                onAction: { pending = ($0, prescription) }
            )
        }
        .sheet(item: $adjusting) { prescription in
            WeekAdjustSheet(prescription: prescription, week: week(containing: prescription) ?? 1) { changes in
                changeThisWeek(changes)
            }
        }
        .sheet(item: $swapping) { request in
            ExerciseChooser(
                mode: .swap(replacing: request.prescription),
                suggestions: Catalog.alternatives(to: request.prescription.exerciseID)
            ) { picked in
                if let exercise = picked.first { swap(request, to: exercise) }
            }
        }
        .sheet(isPresented: $adding) {
            ExerciseChooser(mode: .add, suggestions: []) { draft.add($0, to: dayKey) }
        }
    }

    private var nameSection: some View {
        Section {
            LabeledContent("Name") {
                TextField("Name", text: name).multilineTextAlignment(.trailing).foregroundStyle(Palette.ink2)
            }
            // On any days the days have no weekday; their order is their place in the week.
            if draft.plan.schedule == .setDays {
                Picker("Day", selection: weekday) {
                    if weekday.wrappedValue == nil { Text("Any day").tag(Weekday?.none) }
                    ForEach(Weekday.allCases, id: \.self) { Text(verbatim: $0.name).tag(Weekday?.some($0)) }
                }
            }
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
                Button("Add exercise", glyph: "plus") { adding = true }
                    .foregroundStyle(Palette.accentText)
                    .listRowBackground(Palette.surface1)
            }
        } header: {
            SectionLabel(verbatim: day.prescriptions.isEmpty ? "Exercises" : PlanText.summary(day, defaultRest: rest))
        } footer: {
            Text("Touch and hold an exercise to change, move, reorder or delete it.")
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
        case .swap: swapping = SwapRequest(prescription: prescription, thisWeekOnly: false)
        case .move(let dayKey): Motion.animate(.layout) { draft.moveSlot(prescription.slotKey, toDay: dayKey) }
        case .reorder: Motion.animate(.layout) { reordering = true }
        case .superset: Motion.animate(.layout) { draft.toggleSuperset(prescription.slotKey) }
        case .history: onRoute?(.exercise(id: prescription.exerciseID))
        case .delete: Motion.animate(.layout) { draft.remove(prescription.slotKey) }
        case .adjustThisWeek: adjusting = prescription
        case .swapThisWeek: swapping = SwapRequest(prescription: prescription, thisWeekOnly: true)
        case .skipThisWeek: changeThisWeek([.skipExercise(slotKey: prescription.slotKey)])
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
