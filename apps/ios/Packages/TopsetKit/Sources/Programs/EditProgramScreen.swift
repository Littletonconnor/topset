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
    @State private var failure: String?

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
                        Button("Cancel") {
                            if draft?.changes.isEmpty ?? true { dismiss() } else { confirmingDiscard = true }
                        }
                    }
                }
                .confirmationDialog("Discard your changes?", isPresented: $confirmingDiscard, titleVisibility: .visible)
            {
                Button("Discard changes", role: .destructive) { dismiss() }
                Button("Keep editing", role: .cancel) {}
            }
                .navigationDestination(for: Step.self) { destination($0) }
                .alert("Couldn't save", isPresented: showsFailure) {
                    Button("OK") { failure = nil }
                } message: {
                    Text(verbatim: failure ?? "")
                }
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
                        ProgramBook(context: context).end(program)
                        dismiss()
                    })
            } else {
                ContentUnavailableView("Nothing to edit", systemImage: "list.bullet.rectangle")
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
                    draft: draft, title: reviewTitle, detail: reviewDetail, saveTitle: saveTitle
                ) {
                    save(draft)
                }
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
