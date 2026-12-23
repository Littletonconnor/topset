import Contracts
import DesignSystem
import Store
import SwiftUI
import Training

/// The editor's first page, what changes most often first: the name, when you
/// train and the days, then length, how weights go up, the week the changes
/// start, and ending the program. A bar at the bottom counts unsaved
/// changes and opens the review.
struct EditProgramForm: View {
    @Bindable var draft: PlanDraft
    let subject: EditProgramScreen.Subject
    let currentWeek: Int
    let onReview: () -> Void
    let onEnd: (Program) -> Void

    @State private var confirmingEnd = false

    var body: some View {
        Form {
            SceneSection(
                SceneCard(
                    draft.plan.leadLift ?? draft.goal.liftID,
                    title: Text("^[\(draft.plan.days.count) day](inflect: true) a week"),
                    detail: Text("^[\(draft.plan.weeks) week](inflect: true)")))
            nameSection
            scheduleSection
            daysSection
            lengthSection
            progressionSection
            if case .program = subject, draft.plan.weeks > currentWeek {
                fromWeekSection
            }
            if case .program(let program) = subject {
                endSection(program)
            }
        }
        .scrollContentBackground(.hidden)
        .scrollEdgeEffectStyle(.hard, for: .top)
        .background(Palette.bg)
        .safeAreaBar(edge: .bottom) {
            if !draft.changes.isEmpty {
                unsavedBar
            }
        }
        .motion(.layout, value: draft.changes.isEmpty)
    }

    private var nameSection: some View {
        Section(label: "Program") {
            TextField("Name", text: $draft.plan.name)
        }
    }

    private var scheduleSection: some View {
        Section {
            SchedulePicker(draft: draft)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
        } header: {
            SectionLabel("When you train")
        } footer: {
            Text(
                verbatim: draft.plan.schedule == .anyDays
                    ? SchedulePicker.footer(days: draft.plan.days.count)
                    : "Each day below is on its weekday. Tap a day to move it.")
        }
    }

    private var lengthSection: some View {
        Section {
            NumberField("Length", count: $draft.plan.weeks, unit: "weeks", in: max(1, currentWeek)...26)
            DeloadPicker(plan: $draft.plan)
        } header: {
            SectionLabel("Length and deload")
        }
    }

    private var progressionSection: some View {
        Section {
            ProgressionMenu(progression: $draft.plan.progression)
            RampToggle(plan: $draft.plan)
        } header: {
            InfoHeader("How weights go up", topic: .progression)
        }
    }

    private var fromWeekSection: some View {
        Section {
            Picker("Changes apply from", selection: $draft.fromWeek) {
                ForEach(currentWeek...draft.plan.weeks, id: \.self) { week in
                    Text(verbatim: week == currentWeek ? "Week \(week) (now)" : "Week \(week)").tag(week)
                }
            }
        } footer: {
            Text("Finished weeks stay as you trained them.")
        }
    }

    private var daysSection: some View {
        Section {
            ForEach(Array(draft.plan.days.enumerated()), id: \.element.id) { index, day in
                NavigationLink(value: EditProgramScreen.Step.day(day.dayKey)) { DayRow(day: day, place: index + 1) }
                    .contextMenu {
                        Button("Delete day", systemImage: "trash", role: .destructive) {
                            Motion.animate(.layout) { draft.removeDay(day.dayKey) }
                        }
                        .disabled(draft.plan.days.count == 1)
                    }
            }
            if draft.plan.days.count < 7 {
                Button("Add a day", systemImage: "plus") { Motion.animate(.layout) { draft.addDay() } }
                    .foregroundStyle(Palette.accentText)
            }
        } header: {
            SectionLabel("Days")
        } footer: {
            Text("Tap a day, then touch and hold an exercise to change it.")
        }
    }

    private func endSection(_ program: Program) -> some View {
        Section {
            Button("Stop this program", role: .destructive) { confirmingEnd = true }
                .confirmationDialog(
                    "Stop \(program.name)?", isPresented: $confirmingEnd, titleVisibility: .visible
                ) {
                    Button("Stop program", role: .destructive) { onEnd(program) }
                } message: {
                    Text("It moves to All programs and keeps your place, so you can pick it up again later.")
                }
        }
    }

    private var unsavedBar: some View {
        VStack(spacing: Space.s2) {
            let count = draft.changes.count
            Text(verbatim: "\(count) change\(count == 1 ? "" : "s") · not saved yet")
                .font(.topsetFootnote.weight(.semibold))
                .foregroundStyle(Palette.ink2)
            PrimaryButton("Review changes", action: onReview)
                .disabled(!draft.isComplete)
        }
        .padding(.horizontal, Space.s4)
        .padding(.bottom, Space.s2)
        .motionTransition(.slide(.bottom))
    }
}
