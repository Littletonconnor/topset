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
/// accepting it. Edits left unsaved when the app closes are there when the
/// editor opens again.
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

    @Environment(\.modelContext) var context
    @Environment(\.dismiss) var dismiss
    @Query(sort: \Athlete.createdAt) private var athletes: [Athlete]
    @State private var draft: PlanDraft?
    @State private var path: [Step] = []
    @State private var confirmingDiscard = false
    @State private var failure: String?
    /// Saved or thrown away, so nothing is kept from here on.
    @State private var isDone = false

    init(program: Program) {
        subject = .program(program)
    }

    init(proposal: Proposal) {
        subject = .proposal(proposal)
    }

    var body: some View {
        NavigationStack(path: $path) {
            root
                .navigationTitle(title)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(role: .close) {
                            if draft?.changes.isEmpty ?? true { finish() } else { confirmingDiscard = true }
                        }
                        .confirmationDialog(
                            "Discard your changes?", isPresented: $confirmingDiscard, titleVisibility: .visible
                        ) {
                            Button("Discard changes", role: .destructive, action: finish)
                            Button("Keep editing", role: .cancel) {}
                        }
                    }
                }
                .navigationDestination(for: Step.self) { destination($0) }
                .alert("Couldn't save", isPresented: showsFailure) {
                    Button("OK") { failure = nil }
                } message: {
                    Text(verbatim: failure ?? "")
                }
        }
        .background {
            if let draft { Color.clear.modifier(KeepsPlan(draft: draft, id: keptID, isOn: !isDone)) }
        }
        .interactiveDismissDisabled(!(draft?.changes.isEmpty ?? true))
        .onAppear(perform: load)
    }

    private var root: some View {
        Group {
            if let draft {
                EditProgramForm(
                    draft: draft, subject: subject, currentWeek: currentWeek,
                    onReview: { path.append(.review) },
                    onEnd: { program in
                        ProgramBook(context: context).stop(program)
                        finish()
                    })
            } else {
                EmptyPage(
                    "front-rack-carry", title: Text("Start with a program"),
                    detail: Text("Build one in Train, then edit it here."))
            }
        }
    }

    @ViewBuilder
    private func destination(_ step: Step) -> some View {
        if let draft {
            switch step {
            case .day(let key): DayEditorScreen(draft: draft, dayKey: key, onRoute: nil, thisWeek: runningProgram)
            case .review:
                ReviewChangesScreen(
                    review: review(of: draft), draft: draft, mode: reviewMode, programName: draft.plan.name,
                    starts: starts(draft),
                    onSave: { save(draft) },
                    onDiscard: discard)
            }
        }
    }

    private var showsFailure: Binding<Bool> {
        Binding(get: { failure != nil }, set: { if !$0 { failure = nil } })
    }

    /// The program being edited, when it is the one running now.
    private var runningProgram: Program? {
        guard case .program(let program) = subject, program.status == .active else { return nil }
        return program
    }

    var currentWeek: Int {
        guard case .program(let program) = subject else { return 1 }
        return program.calendar?.currentWeek() ?? 1
    }

    private var title: String {
        switch subject {
        case .program: "Edit program"
        case .proposal(let proposal): "Edit \(proposal.authorName)'s draft"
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
        draft?.takeBack(keptID, currentWeek: currentWeek)
    }

    private var keptID: String {
        switch subject {
        case .program(let program): program.id
        case .proposal(let proposal): proposal.id
        }
    }

    /// Closes the editor with nothing left to come back to.
    func finish() {
        isDone = true
        KeptPlan.forget(keptID)
        dismiss()
    }

    private func save(_ draft: PlanDraft) {
        let book = ProgramBook(context: context)
        switch subject {
        case .program(let program):
            book.save(draft.plan, to: program, fromWeek: draft.fromWeek)
            finish()
        case .proposal(let proposal):
            do {
                try book.accept(proposal, editedPlan: draft.plan)
                finish()
            } catch {
                failure = ProposalFailure.text(error)
            }
        }
    }
}
