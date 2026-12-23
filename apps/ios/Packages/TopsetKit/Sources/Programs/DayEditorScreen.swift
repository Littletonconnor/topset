import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// One day of a plan being built or edited. Tap an exercise to change its
/// sets, reps and weight; its ⋯, or a press and hold, has everything else.
/// Change order uses the system's list reorder.
struct DayEditorScreen: View {
    @Bindable var draft: PlanDraft
    let dayKey: String
    /// nil inside a sheet, where another screen can't open on top.
    let onRoute: ((ProgramsRoute) -> Void)?
    /// The running program, when this day can also change for this week only.
    var thisWeek: Program?

    @Environment(\.modelContext) private var context
    @State private var editing: Prescription?
    @State private var options: Prescription?
    @State private var swapping: SwapRequest?
    @State private var adjusting: Prescription?
    @State private var supersetting: Prescription?
    @State private var adding = false
    @State private var reordering = false
    @State private var held = 0
    /// Delete was picked from the ⋯, so the options sheet opens on its question.
    @State private var deleting = false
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
            scene(day)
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
                    Button(role: .confirm) { Motion.animate(.layout) { reordering = false } }
                }
            }
        }
        .cue(.lightTap, trigger: held)
        .sheet(item: $editing) { prescription in
            SlotEditorSheet(prescription: prescription, dayName: day.name) { draft.update($0) }
        }
        .sheet(item: $options, onDismiss: runPending) { prescription in
            SlotOptionsSheet(
                prescription: prescription,
                otherDays: draft.plan.days.filter { $0.dayKey != dayKey },
                canSuperset: prescription.superset != nil || !candidates(in: day, besides: [prescription]).isEmpty,
                canShowHistory: onRoute != nil,
                fromWeek: draft.fromWeek,
                weeks: draft.plan.weeks,
                week: week(containing: prescription),
                deleting: deleting,
                onAction: { pending = ($0, prescription) }
            )
        }
        .sheet(item: $supersetting) { prescription in
            supersetSheet(prescription, in: day)
        }
        .sheet(item: $adjusting) { prescription in
            WeekAdjustSheet(prescription: prescription, week: week(containing: prescription) ?? 1) { changes in
                changeThisWeek(changes)
            }
        }
        .sheet(item: $swapping) { request in
            ExerciseChooser(
                mode: .swap(replacing: request.prescription),
                suggestions: Catalog.alternatives(
                    to: request.prescription.exerciseID, fit: .lifter(in: context))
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
                HStack(spacing: 0) {
                    SlotRow(prescription: prescription, pairedWith: partner(of: prescription, in: day))
                        .contentShape(.rect)
                        .onTapGesture { if !reordering { editing = prescription } }
                        .onLongPressGesture(minimumDuration: 0.4) {
                            guard !reordering else { return }
                            held += 1
                            showOptions(prescription)
                        }
                        .accessibilityAddTraits(.isButton)
                        .accessibilityAction(named: "Options") { showOptions(prescription) }
                    if !reordering { menu(prescription, in: day) }
                }
                .listRowBackground(Palette.surface1)
            }
            .onMove { draft.move(in: dayKey, from: $0, to: $1) }
            if !reordering, day.prescriptions.count < 15 {
                Button("Add exercise", systemImage: "plus") { adding = true }
                    .foregroundStyle(Palette.accentText)
                    .listRowBackground(Palette.surface1)
            }
        } header: {
            SectionLabel(verbatim: day.prescriptions.isEmpty ? "Exercises" : PlanText.summary(day, defaultRest: rest))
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
        case .superset: supersetting = prescription
        case .history: onRoute?(.exercise(id: prescription.exerciseID))
        case .delete: Motion.animate(.layout) { draft.remove(prescription.slotKey) }
        case .adjustThisWeek: adjusting = prescription
        case .swapThisWeek: swapping = SwapRequest(prescription: prescription, thisWeekOnly: true)
        case .skipThisWeek: changeThisWeek([.skipExercise(slotKey: prescription.slotKey)])
        }
    }

    private var name: Binding<String> {
        Binding(get: { draft.day(dayKey)?.name ?? "" }, set: { draft.rename(dayKey, to: $0) })
    }

    private var weekday: Binding<Weekday?> {
        Binding(get: { draft.day(dayKey)?.weekday }, set: { draft.setWeekday(dayKey, $0) })
    }
}

/// An exercise's usual rest, its ⋯, and the sheet a press and hold opens.
extension DayEditorScreen {
    fileprivate func rest(_ exerciseID: String) -> Int { Catalog.defaultRest(exerciseID) }

    fileprivate func menu(_ prescription: Prescription, in day: ProgramDay) -> some View {
        let joins = prescription.superset != nil || !candidates(in: day, besides: [prescription]).isEmpty
        let superset = prescription.superset != nil ? "Edit superset" : "Superset with…"
        return MoreMenu("More for \(Catalog.name(prescription.exerciseID))", placement: .inline) {
            SlotOptionsMenu(
                otherDays: draft.plan.days.filter { $0.dayKey != dayKey }, superset: joins ? superset : nil,
                canShowHistory: onRoute != nil, changesThisWeek: week(containing: prescription) != nil,
                onAction: { perform($0, on: prescription) }, onDelete: { showOptions(prescription, deleting: true) })
        }
        .padding(.trailing, -Space.s2)
    }

    fileprivate func showOptions(_ prescription: Prescription, deleting: Bool = false) {
        self.deleting = deleting
        options = prescription
    }
}
