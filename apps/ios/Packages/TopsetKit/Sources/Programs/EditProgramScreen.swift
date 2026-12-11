import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// The plan editor, as a sheet: program settings, the week the changes start,
/// and each day. Edits collect as "3 changes, not saved" until Review saves
/// them as the next version. The same editor changes an AI's draft before
/// accepting it.
struct EditProgramScreen: View {
    enum Subject {
        case program(Program)
        case proposal(Proposal)
    }

    enum Step: Hashable {
        case day(String)
        case review
    }

    let subject: Subject

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Athlete.createdAt) private var athletes: [Athlete]
    @State private var draft: PlanDraft?
    @State private var path: [Step] = []
    @State private var confirmingDiscard = false
    @State private var confirmingEnd = false
    @State private var failure: String?

    init(program: Program) {
        subject = .program(program)
    }

    init(proposal: Proposal) {
        subject = .proposal(proposal)
    }

    var body: some View {
        NavigationStack(path: $path) {
            Group {
                if let draft {
                    form(draft)
                } else {
                    ContentUnavailableView("Nothing to edit", systemImage: "list.bullet.rectangle")
                }
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        if draft?.changes.isEmpty ?? true { dismiss() } else { confirmingDiscard = true }
                    }
                }
            }
            .confirmationDialog("Discard your changes?", isPresented: $confirmingDiscard, titleVisibility: .visible) {
                Button("Discard changes", role: .destructive) { dismiss() }
                Button("Keep editing", role: .cancel) {}
            }
            .navigationDestination(for: Step.self) { step in
                if let draft {
                    switch step {
                    case .day(let key): DayEditorScreen(draft: draft, dayKey: key, onRoute: nil)
                    case .review:
                        ReviewChangesScreen(
                            draft: draft, title: reviewTitle, detail: reviewDetail, saveTitle: saveTitle
                        ) {
                            save(draft)
                        }
                    }
                }
            }
            .alert("Couldn't save", isPresented: showsFailure) {
                Button("OK") { failure = nil }
            } message: {
                Text(verbatim: failure ?? "")
            }
        }
        .interactiveDismissDisabled(!(draft?.changes.isEmpty ?? true))
        .onAppear(perform: load)
    }

    private func form(_ draft: PlanDraft) -> some View {
        @Bindable var draft = draft
        return Form {
            Section("Program") {
                TextField("Name", text: $draft.plan.name)
                Stepper(value: $draft.plan.weeks, in: max(1, currentWeek)...26) {
                    LabeledContent("Length", value: "\(draft.plan.weeks) weeks")
                }
                DeloadPicker(plan: $draft.plan)
            }
            Section("How weights go up") {
                ProgressionPicker(progression: $draft.plan.progression)
            }
            if case .program = subject, draft.plan.weeks > currentWeek {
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
            Section {
                ForEach(draft.plan.days) { day in
                    NavigationLink(value: Step.day(day.dayKey)) { DayRow(day: day) }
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
                Text("Days")
            } footer: {
                Text("Tap a day, then long-press an exercise to change it.")
            }
            if case .program(let program) = subject {
                Section {
                    Button("End this program", role: .destructive) { confirmingEnd = true }
                        .confirmationDialog(
                            "End \(program.name)?", isPresented: $confirmingEnd, titleVisibility: .visible
                        ) {
                            Button("End program", role: .destructive) {
                                ProgramBook(context: context).end(program)
                                dismiss()
                            }
                        } message: {
                            Text("It moves to Your programs, with its history. You can undo this from the change log.")
                        }
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .safeAreaBar(edge: .bottom) {
            if !draft.changes.isEmpty {
                VStack(spacing: Space.s2) {
                    let count = draft.changes.count
                    Text(verbatim: "\(count) change\(count == 1 ? "" : "s") · not saved yet")
                        .font(.topsetFootnote.weight(.semibold))
                        .foregroundStyle(Palette.ink2)
                    PrimaryButton("Review changes") { path.append(.review) }
                        .disabled(!draft.isComplete)
                }
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s2)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.snappy, value: draft.changes.isEmpty)
    }

    private var showsFailure: Binding<Bool> {
        Binding(get: { failure != nil }, set: { if !$0 { failure = nil } })
    }

    private var currentWeek: Int {
        guard case .program(let program) = subject else { return 1 }
        return program.calendar?.currentWeek() ?? 1
    }

    private var title: String {
        switch subject {
        case .program(let program): "Version \(program.current?.number ?? 1) · editing"
        case .proposal(let proposal): "\(proposal.authorName)'s draft · editing"
        }
    }

    private var reviewTitle: String {
        switch subject {
        case .program(let program): "Save as version \((program.current?.number ?? 0) + 1)?"
        case .proposal: "Accept with your changes?"
        }
    }

    private var reviewDetail: String {
        let name = draft?.plan.name ?? ""
        switch subject {
        case .program(let program):
            let week = draft?.fromWeek ?? currentWeek
            return "\(name) · edited by you · from week \(week). "
                + "Version \(program.current?.number ?? 1) stays in the change log, so you can go back any time. "
                + "Your AI sees this version from now on."
        case .proposal(let proposal):
            return "\(name) · \(proposal.authorName), edited by you. Undo it any time from the change log."
        }
    }

    private var saveTitle: LocalizedStringKey {
        switch subject {
        case .program: "Save"
        case .proposal: "Accept"
        }
    }

    private func load() {
        guard draft == nil else { return }
        let athlete = athletes.first
        let book = ProgramBook(context: context)
        let loads: (String) -> Double? = { [context] id in ExerciseStatsQuery.stats(for: id, in: context)?.nextLoadLb }
        let experience = athlete?.experience ?? .intermediate
        switch subject {
        case .program(let program):
            guard let plan = program.current?.plan else { return }
            draft = PlanDraft(
                plan: plan, original: plan, fromWeek: currentWeek, experience: experience, startingLoad: loads)
        case .proposal(let proposal):
            guard let plan = book.preview(proposal).after else { return }
            draft = PlanDraft(plan: plan, original: plan, experience: experience, startingLoad: loads)
        }
    }

    private func save(_ draft: PlanDraft) {
        let book = ProgramBook(context: context)
        switch subject {
        case .program(let program):
            book.save(draft.plan, to: program, fromWeek: draft.fromWeek)
            dismiss()
        case .proposal(let proposal):
            do {
                try book.accept(proposal, editedPlan: draft.plan)
                dismiss()
            } catch {
                failure = ProposalFailure.text(error)
            }
        }
    }
}

/// What to tell the lifter when a draft can't be accepted.
enum ProposalFailure {
    static func text(_ error: ProgramBookError) -> String {
        switch error {
        case .notPending: "This draft was already decided, withdrawn or has expired."
        case .noProgram: "This change is for a program that isn't active on this phone."
        case .doesNotApply: "This change is for an older version of your program. Ask your AI for a fresh one."
        }
    }
}
