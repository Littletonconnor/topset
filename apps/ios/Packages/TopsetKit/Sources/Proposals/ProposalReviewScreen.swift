import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// Reviewing an AI's draft: who sent it and why, exactly what changes, then
/// Accept, Edit or Reject. Nothing reaches the plan until you accept, and
/// either choice can be undone from the change log.
public struct ProposalReviewScreen: View {
    private let onRoute: (ProposalsRoute) -> Void

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query private var proposals: [Proposal]
    @State private var failure: String?
    @State private var decided = 0

    public init(proposalID: String, onRoute: @escaping (ProposalsRoute) -> Void) {
        self.onRoute = onRoute
        _proposals = Query(filter: #Predicate<Proposal> { $0.id == proposalID })
    }

    public var body: some View {
        NavigationStack {
            Group {
                if let proposal = proposals.first, let record = proposal.record {
                    content(proposal, record: record)
                } else {
                    ContentUnavailableView("Draft not found", systemImage: "doc.questionmark")
                }
            }
            .background(Palette.bg)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close", systemImage: "xmark") { dismiss() }
                }
            }
            .alert("Couldn't accept", isPresented: showsFailure) {
                Button("OK") { failure = nil }
            } message: {
                Text(verbatim: failure ?? "")
            }
            .sensoryFeedback(.success, trigger: decided)
        }
    }

    private func content(_ proposal: Proposal, record: ProposalRecord) -> some View {
        let preview = ProgramBook(context: context).preview(proposal)
        return ScrollView {
            VStack(alignment: .leading, spacing: Space.s6) {
                ReviewHeader(proposal: proposal, record: record, before: preview.before)
                WhyCard(reason: record.reason, isNewProgram: proposal.kind == .newProgram)
                switch record.payload {
                case .newProgram:
                    if let plan = preview.after { NewProgramSummary(plan: plan) }
                case .programChange, .sessionAdjustment:
                    ChangeList(diff: record.diff)
                }
                if !proposal.isPending() {
                    StatusNote(proposal: proposal)
                }
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s6)
        }
        .safeAreaBar(edge: .bottom) {
            if proposal.isPending() {
                actions(proposal, canEdit: preview.after != nil)
            }
        }
    }

    private func actions(_ proposal: Proposal, canEdit: Bool) -> some View {
        VStack(spacing: Space.s2) {
            PrimaryButton(proposal.kind == .newProgram ? "Accept and start" : "Accept", systemImage: "checkmark") {
                accept(proposal)
            }
            HStack(spacing: Space.s2) {
                if canEdit, proposal.kind != .sessionAdjustment {
                    SecondaryButton("Edit first") { onRoute(.edit(proposalID: proposal.id)) }
                }
                SecondaryButton(proposal.kind == .newProgram ? "Decline" : "Reject") {
                    ProgramBook(context: context).reject(proposal)
                    decided += 1
                    dismiss()
                }
            }
            Text(footer(proposal))
                .font(.topsetFootnote)
                .foregroundStyle(Palette.ink2)
        }
        .padding(.horizontal, Space.s4)
        .padding(.bottom, Space.s2)
    }

    private func footer(_ proposal: Proposal) -> LocalizedStringKey {
        proposal.kind == .newProgram
            ? "Your current program is kept in Your programs."
            : "Undo either choice from the change log."
    }

    private func accept(_ proposal: Proposal) {
        do {
            try ProgramBook(context: context).accept(proposal)
            decided += 1
            dismiss()
        } catch {
            failure = Self.text(error)
        }
    }

    private var showsFailure: Binding<Bool> {
        Binding(get: { failure != nil }, set: { if !$0 { failure = nil } })
    }

    static func text(_ error: ProgramBookError) -> String {
        switch error {
        case .notPending: "This draft was already decided, withdrawn or has expired."
        case .noProgram: "This change is for a program that isn't active on this phone."
        case .doesNotApply: "This change is for an older version of your program. Ask your AI for a fresh one."
        }
    }
}
