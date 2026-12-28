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

    @Environment(\.modelContext) private var context
    @State private var editing: Prescription?
    @State private var swapping: Prescription?
    @State private var supersetting: Prescription?
    @State private var adding = false
    /// An empty day opened on its exercises once; closing them leaves the day as it is.
    @State private var hasOpened = false
    @State private var reordering = false
    /// The exercise Delete asks about.
    @State private var deleting: Prescription?

    var body: some View {
        if let day = draft.day(dayKey) {
            content(day)
        } else {
            removed
        }
    }

    private func content(_ day: ProgramDay) -> some View {
        List {
            scene(day)
            nameSection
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
                    Button(role: .confirm) { Motion.animate(.layout) { reordering = false } }
                }
            }
        }
        .onAppear(perform: openIfEmpty)
        .sheet(item: $editing) { prescription in
            SlotEditorSheet(prescription: prescription, dayName: day.name) { draft.update($0) }
        }
        .sheet(item: $supersetting) { prescription in
            supersetSheet(prescription, in: day)
        }
        .sheet(item: $swapping) { prescription in
            ExerciseChooser(
                mode: .swap(replacing: prescription),
                suggestions: Catalog.alternatives(to: prescription.exerciseID, fit: .lifter(in: context))
            ) { picked in
                if let exercise = picked.first { draft.swap(prescription.slotKey, to: exercise) }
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
                        .contextMenu { if !reordering { menuItems(prescription, in: day) } }
                        .accessibilityAddTraits(.isButton)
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
            SectionLabel("Exercises")
        }
    }

    private func perform(_ action: SlotOptionsMenu.Action, on prescription: Prescription) {
        switch action {
        case .edit: editing = prescription
        case .swap: swapping = prescription
        case .move(let dayKey): Motion.animate(.layout) { draft.moveSlot(prescription.slotKey, toDay: dayKey) }
        case .reorder: Motion.animate(.layout) { reordering = true }
        case .superset: supersetting = prescription
        case .history: onRoute?(.exercise(id: prescription.exerciseID))
        case .delete: deleting = prescription
        }
    }

    private var name: Binding<String> {
        Binding(get: { draft.day(dayKey)?.name ?? "" }, set: { draft.rename(dayKey, to: $0) })
    }

    private var weekday: Binding<Weekday?> {
        Binding(get: { draft.day(dayKey)?.weekday }, set: { draft.setWeekday(dayKey, $0) })
    }
}

/// What an exercise's ⋯ and a press and hold offer, and Delete's question.
extension DayEditorScreen {
    /// A day with nothing in it is opened to add exercises.
    fileprivate func openIfEmpty() {
        if !hasOpened, draft.day(dayKey)?.prescriptions.isEmpty == true { adding = true }
        hasOpened = true
    }

    fileprivate func menu(_ prescription: Prescription, in day: ProgramDay) -> some View {
        let name = Catalog.name(prescription.exerciseID)
        return MoreMenu("More for \(name)", placement: .inline) { menuItems(prescription, in: day) }
            .confirmationDialog(
                Text("Delete \(name)?"),
                isPresented: Binding(get: { deleting == prescription }, set: { if !$0 { deleting = nil } }),
                titleVisibility: .visible
            ) {
                Button("Delete from program", role: .destructive) {
                    Motion.animate(.layout) { draft.remove(prescription.slotKey) }
                }
            } message: {
                Text("Your past sets stay in your history and charts. Only the plan changes.")
            }
            .padding(.trailing, -Space.s2)
    }

    fileprivate func menuItems(_ prescription: Prescription, in day: ProgramDay) -> some View {
        let joins = prescription.superset != nil || !candidates(in: day, besides: [prescription]).isEmpty
        let superset = prescription.superset != nil ? "Edit superset" : "Superset with…"
        return SlotOptionsMenu(
            otherDays: draft.plan.days.filter { $0.dayKey != dayKey }, superset: joins ? superset : nil,
            canShowHistory: onRoute != nil
        ) { perform($0, on: prescription) }
    }
}
