import Contracts
import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// Step 1 of building: name, goal, length, deload, training days and how
/// weights go up. Every control is a system one.
struct BasicsForm: View {
    @Bindable var draft: PlanDraft
    /// The program a copy came from, named in a banner above the form.
    var copiedFrom: CopySource?
    let onNext: () -> Void

    var body: some View {
        Form {
            nameSection
            Section {
                Picker("Goal", selection: $draft.goal) {
                    Text("Strength").tag(Goal.strength)
                    Text("Muscle").tag(Goal.muscle)
                    Text("General").tag(Goal.general)
                }
                .pickerStyle(.segmented)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
            } header: {
                SectionLabel("Goal")
            } footer: {
                Text(verbatim: "Sets the starting rep ranges: \(goalNote)")
            }
            Section {
                NumberField("Length", count: $draft.plan.weeks, unit: "weeks", in: 1...26)
                DeloadPicker(plan: $draft.plan)
            } header: {
                SectionLabel("Length and deload")
            }
            daysSection
            Section {
                ProgressionPicker(progression: $draft.plan.progression)
                RampToggle(plan: $draft.plan)
            } header: {
                InfoHeader("How weights go up", topic: .progression)
            }
        }
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle(copiedFrom == nil ? "New program" : "Copy a program")
        .navigationBarTitleDisplayMode(.inline)
        .cue(.selection, trigger: draft.goal)
        .safeAreaBar(edge: .bottom) {
            PrimaryButton("Next: days") {
                draft.nameIfBlank()
                onNext()
            }
            .disabled(draft.plan.days.isEmpty)
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s2)
        }
    }

    /// The Set days / Any days choice on its own, like Goal, then its detail in
    /// a card of its own: the weekday strip, or how many days a week.
    @ViewBuilder private var daysSection: some View {
        Section {
            SchedulePicker(draft: draft)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
        } header: {
            SectionLabel("When you train")
        }
        if draft.plan.schedule == .anyDays {
            Section {
                NumberField("Days a week", count: dayCount, in: 1...7)
            } footer: {
                Text(verbatim: SchedulePicker.footer(days: draft.plan.days.count))
            }
        } else {
            Section {
                ToggleStrip(
                    items: Weekday.allCases, selected: draft.weekdays, minimum: 1,
                    letter: { String($0.short.prefix(1)) }, name: { $0.name }
                ) { draft.setWeekdays($0) }
                .inFixedShape()
            } footer: {
                Text(verbatim: SchedulePicker.setDaysFooter(days: draft.plan.days.count))
            }
        }
    }

    private var dayCount: Binding<Int> {
        Binding(get: { draft.plan.days.count }, set: { draft.setDayCount($0) })
    }

    /// What a copy came from, then the name under "Step 1 of 3".
    @ViewBuilder private var nameSection: some View {
        if let copiedFrom {
            Section { CopyBanner(source: copiedFrom) }
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
        }
        Section {
            TextField("Name", text: $draft.plan.name, prompt: Text(verbatim: draft.suggestedName))
                .textInputAutocapitalization(.words)
        } header: {
            StepHeader(step: 1, title: "The basics", lift: draft.goal.liftID)
        }
    }

    private var goalNote: String {
        let reps = StartingPlan.reps(goal: draft.goal, experience: draft.experience, mechanic: .compound)
        let isolation = StartingPlan.reps(goal: draft.goal, experience: draft.experience, mechanic: .isolation)
        return "compound lifts \(decimalText(reps.min))–\(decimalText(reps.max)) reps, "
            + "isolation \(decimalText(isolation.min))–\(decimalText(isolation.max))."
    }
}

/// A builder step's title over the lifter, with "Step 1 of 3" under it.
struct StepHeader: View {
    let step: Int
    let title: LocalizedStringKey
    /// The program's first lift, or its goal's before it has one.
    let lift: String

    var body: some View {
        SceneCard(lift, title: Text(title), detail: Text("Step \(step) of 3"))
            .padding(.bottom, Space.s2)
            .listRowInsets(EdgeInsets())
    }
}

/// No planned week (deload when lifts stall), or a row for each deload week
/// inside the program, so changing one never drops another.
struct DeloadPicker: View {
    @Binding var plan: ProgramSpec

    var body: some View {
        let weeks = plan.deload?.weeks.sorted() ?? []
        ForEach(0..<max(1, weeks.count), id: \.self) { index in
            Picker(index == 0 ? "Deload" : "Deload \(index + 1)", selection: week(at: index, of: weeks)) {
                Text(weeks.count > 1 ? "None" : "When lifts stall").tag(Int?.none)
                ForEach(1...max(1, plan.weeks), id: \.self) { week in
                    if !weeks.contains(week) || weeks[index] == week {
                        Text(verbatim: "Week \(week)").tag(Int?.some(week))
                    }
                }
            }
        }
    }

    private func week(at index: Int, of weeks: [Int]) -> Binding<Int?> {
        Binding(
            get: { weeks.indices.contains(index) ? weeks[index] : nil },
            set: { plan.deload = Self.moving(plan.deload, at: index, to: $0) }
        )
    }

    /// The deload with one of its weeks, in order, moved or taken out; nil once none is left.
    static func moving(_ deload: PlanDeload?, at index: Int, to week: Int?) -> PlanDeload? {
        var weeks = deload?.weeks.sorted() ?? []
        if weeks.indices.contains(index) { weeks.remove(at: index) }
        if let week { weeks.append(week) }
        guard !weeks.isEmpty else { return nil }
        var moved = deload ?? PlanDeload(weeks: [])
        moved.weeks = Set(weeks).sorted()
        return moved
    }
}

/// The same choice as one row, for the editor: the rule in use and what it
/// means, with the others in its menu.
struct ProgressionMenu: View {
    @Binding var progression: PlanProgression

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s1) {
            LabeledContent("Rule") {
                Picker("Rule", selection: kind) {
                    ForEach(PlanProgression.Kind.allCases, id: \.self) { kind in
                        Text(verbatim: kind.title).tag(kind)
                    }
                }
                .pickerStyle(.menu)
                .labelsHidden()
            }
            Text(verbatim: progression.kind.detail).font(.topsetFootnote).foregroundStyle(Palette.ink2)
        }
    }

    private var kind: Binding<PlanProgression.Kind> {
        Binding(get: { progression.kind }, set: { progression = PlanProgression(kind: $0) })
    }
}

/// Double progression, fixed, or your AI adjusts, each with what it means.
struct ProgressionPicker: View {
    @Binding var progression: PlanProgression

    var body: some View {
        Picker("How weights go up", selection: kind) {
            ForEach(PlanProgression.Kind.allCases, id: \.self) { kind in
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: kind.title).font(.topsetHeadline)
                    Text(verbatim: kind.detail).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
                .tag(kind)
            }
        }
        .pickerStyle(.inline)
        .labelsHidden()
    }

    private var kind: Binding<PlanProgression.Kind> {
        Binding(get: { progression.kind }, set: { progression = PlanProgression(kind: $0) })
    }
}
