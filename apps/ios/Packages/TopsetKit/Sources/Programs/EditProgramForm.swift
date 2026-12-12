import Contracts
import DesignSystem
import Store
import SwiftUI

/// The editor's first page: program settings, the week the changes start,
/// the days, and ending the program. A bar at the bottom counts unsaved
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
            programSection
            if case .program = subject, draft.plan.weeks > currentWeek {
                fromWeekSection
            }
            daysSection
            if case .program(let program) = subject {
                endSection(program)
            }
        }
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .safeAreaBar(edge: .bottom) {
            if !draft.changes.isEmpty {
                unsavedBar
            }
        }
        .animation(.snappy, value: draft.changes.isEmpty)
    }

    private var programSection: some View {
        Group {
            Section(label: "Program") {
                TextField("Name", text: $draft.plan.name)
                Stepper(value: $draft.plan.weeks, in: max(1, currentWeek)...26) {
                    LabeledContent("Length", value: "\(draft.plan.weeks) weeks")
                }
                DeloadPicker(plan: $draft.plan)
            }
            Section(label: "How weights go up") {
                ProgressionPicker(progression: $draft.plan.progression)
            }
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
            Text("Finished weeks never change, so your history stays true.")
        }
    }

    private var daysSection: some View {
        Section {
            ForEach(draft.plan.days) { day in
                NavigationLink(value: EditProgramScreen.Step.day(day.dayKey)) { DayRow(day: day) }
                    .contextMenu {
                        Button("Delete day", systemImage: "trash", role: .destructive) {
                            withAnimation { draft.removeDay(day.dayKey) }
                        }
                        .disabled(draft.plan.days.count == 1)
                    }
            }
            if draft.plan.days.count < 7 {
                Button("Add a day", systemImage: "plus") { withAnimation { draft.addDay() } }
                    .foregroundStyle(Palette.accentText)
            }
        } header: {
            SectionLabel("Days")
        } footer: {
            Text("Tap a day, then long-press an exercise to change it.")
        }
    }

    private func endSection(_ program: Program) -> some View {
        Section {
            Button("End this program", role: .destructive) { confirmingEnd = true }
                .confirmationDialog(
                    "End \(program.name)?", isPresented: $confirmingEnd, titleVisibility: .visible
                ) {
                    Button("End program", role: .destructive) { onEnd(program) }
                } message: {
                    Text("It moves to Your programs, with its history. You can undo this from the change log.")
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
        .transition(.move(edge: .bottom).combined(with: .opacity))
    }
}
