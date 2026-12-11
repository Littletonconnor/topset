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
    let onNext: () -> Void

    var body: some View {
        Form {
            Section {
                TextField("Name", text: $draft.plan.name, prompt: Text("Upper/Lower"))
                    .textInputAutocapitalization(.words)
            } header: {
                StepHeader(step: 1, title: "The basics")
            }
            Section {
                Picker("Goal", selection: $draft.goal) {
                    Text("Strength").tag(Goal.strength)
                    Text("Muscle").tag(Goal.muscle)
                    Text("General").tag(Goal.general)
                }
                .pickerStyle(.segmented)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
            } footer: {
                Text(verbatim: "Sets the default rep ranges. \(goalNote)")
            }
            Section {
                Stepper(value: $draft.plan.weeks, in: 1...26) {
                    LabeledContent("Length", value: "\(draft.plan.weeks) weeks")
                }
                DeloadPicker(plan: $draft.plan)
            } footer: {
                Text("A deload is a lighter week to recover: one set fewer, 10% less weight.")
            }
            Section {
                WeekdayToggles(selected: draft.weekdays) { draft.setWeekdays($0) }
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets())
            } header: {
                Text(verbatim: "Training days · \(draft.plan.days.count) a week")
            }
            Section("How weights go up") {
                ProgressionPicker(progression: $draft.plan.progression)
            }
        }
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle("New program")
        .navigationBarTitleDisplayMode(.inline)
        .sensoryFeedback(.selection, trigger: draft.goal)
        .safeAreaBar(edge: .bottom) {
            PrimaryButton("Next: days", action: onNext)
                .disabled(draft.plan.name.trimmingCharacters(in: .whitespaces).isEmpty || draft.plan.days.isEmpty)
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s2)
        }
    }

    private var goalNote: String {
        let reps = StartingPlan.reps(goal: draft.goal, experience: draft.experience, mechanic: .compound)
        let isolation = StartingPlan.reps(goal: draft.goal, experience: draft.experience, mechanic: .isolation)
        return "Compound lifts \(decimalText(reps.min))–\(decimalText(reps.max)) reps, "
            + "isolation \(decimalText(isolation.min))–\(decimalText(isolation.max))."
    }
}

/// "STEP 1 OF 3" above a step's title.
struct StepHeader: View {
    let step: Int
    let title: LocalizedStringKey

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s1) {
            SectionLabel(verbatim: "Step \(step) of 3", accent: true)
            Text(title).font(.topsetTitle1).foregroundStyle(Palette.ink).textCase(nil)
        }
        .padding(.bottom, Space.s2)
        .listRowInsets(EdgeInsets())
    }
}

/// Seven day buttons, Monday first. At least one stays on.
struct WeekdayToggles: View {
    let selected: [Weekday]
    let onChange: ([Weekday]) -> Void

    var body: some View {
        HStack(spacing: Space.s1) {
            ForEach(Weekday.allCases, id: \.self) { day in
                let on = selected.contains(day)
                Button {
                    let next = on ? selected.filter { $0 != day } : selected + [day]
                    if !next.isEmpty { onChange(next) }
                } label: {
                    Text(verbatim: String(day.short.prefix(1)))
                        .font(.topsetHeadline)
                        .foregroundStyle(on ? Palette.onAccent : Palette.ink)
                        .frame(maxWidth: .infinity, minHeight: HitTarget.min)
                        .background(on ? Palette.accent : Palette.fillControl, in: .rect(cornerRadius: Radius.sm))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text(verbatim: day.name))
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
        .sensoryFeedback(.selection, trigger: selected)
    }
}

/// None, or one deload week inside the program.
struct DeloadPicker: View {
    @Binding var plan: ProgramSpec

    var body: some View {
        Picker("Deload", selection: week) {
            Text("None").tag(Int?.none)
            ForEach(1...max(1, plan.weeks), id: \.self) { week in
                Text(verbatim: "Week \(week)").tag(Int?.some(week))
            }
        }
    }

    private var week: Binding<Int?> {
        Binding(
            get: { plan.deload?.weeks.first },
            set: { week in
                plan.deload = week.map { PlanDeload(weeks: [$0], setsDelta: plan.deload?.setsDelta ?? -1) }
            }
        )
    }
}

/// Double progression, fixed, or your AI adjusts, each with what it means.
struct ProgressionPicker: View {
    @Binding var progression: PlanProgression

    var body: some View {
        Picker("How weights go up", selection: kind) {
            ForEach(PlanProgression.Kind.allCases, id: \.self) { kind in
                VStack(alignment: .leading, spacing: 2) {
                    Text(title(kind)).font(.topsetHeadline)
                    Text(detail(kind)).font(.topsetFootnote).foregroundStyle(Palette.ink2)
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

    private func title(_ kind: PlanProgression.Kind) -> LocalizedStringKey {
        switch kind {
        case .double: "Double progression"
        case .fixed: "Fixed"
        case .ai: "Let my AI adjust"
        }
    }

    private func detail(_ kind: PlanProgression.Kind) -> LocalizedStringKey {
        switch kind {
        case .double: "When every set hits the top of the range, add weight next time. Otherwise add reps."
        case .fixed: "Same weights all block. You change them yourself."
        case .ai: "Claude or ChatGPT proposes changes as drafts each week."
        }
    }
}
