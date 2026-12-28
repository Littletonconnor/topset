import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// Reviewing an AI's draft: who sent it and why, the change as the title,
/// three figures, every change by day, weekly sets against the range and
/// anything worth a look, then Accept, Edit first or Reject. Nothing reaches
/// the plan until you accept, and either choice can be undone from the change log.
public struct ProposalReviewScreen: View {
    let onRoute: (ProposalsRoute) -> Void

    @Environment(\.modelContext) var context
    @Environment(\.dismiss) var dismiss
    @Environment(\.openURL) var openURL
    @Environment(\.practice) var practice
    @Query private var proposals: [Proposal]
    @Query(ProgramQuery.all()) private var programs: [Program]
    @State var failure: String?
    @State var decided = 0
    @State var rejecting = false
    /// The fit check of the plan the draft makes, worked out when that plan changes.
    @State private var fitRows: [FitCheckCard.Row] = []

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
                    EmptyPage(
                        "front-rack-carry", title: Text("This draft was withdrawn"),
                        detail: Text("Your program is as you left it, in Train."))
                }
            }
            .background(Palette.bg)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { dismiss() }
                }
            }
            .alert("Couldn't accept", isPresented: showsFailure) {
                Button("OK") { failure = nil }
            } message: {
                Text(verbatim: failure ?? "")
            }
            .cue(.success, trigger: decided)
        }
    }

    private func content(_ proposal: Proposal, record: ProposalRecord) -> some View {
        let book = ProgramBook(context: context)
        let running = programs.first { $0.status == .active }?.current?.plan
        let preview = ProgramBook.preview(proposal, running: running)
        let draft = DraftReview(
            proposal: proposal, record: record, before: preview.before, after: preview.after,
            running: running)
        return ScrollView {
            VStack(alignment: .leading, spacing: Space.s6) {
                header(
                    proposal, record: record, draft: draft, lead: (preview.after ?? preview.before)?.leadLift)
                if draft.isStale {
                    ReviewNotice(
                        .error, title: String(localized: "This draft is out of date"),
                        detail: String(
                            localized:
                                "Your program changed after \(proposal.authorName) wrote it, so it no longer fits. Ask for a fresh one, or reject it."
                        ))
                }
                if preview.after != nil, !draft.isStale, !fitRows.isEmpty {
                    FitCheckCard(
                        rows: fitRows,
                        asIs: preview.before == nil ? "You can still start it as is." : "You can still accept it as is."
                    )
                }
                if let summary = draft.summary { ReviewSummary(summary) }
                details(of: draft, record: record, proposal: proposal, keyed: preview.after)
                    .opacity(draft.isStale ? 0.45 : 1)
                if !proposal.isPending() {
                    StatusNote(proposal: proposal)
                }
            }
            .padding(.horizontal, Space.s5)
            .padding(.top, Space.s2)
            .padding(.bottom, Space.s6)
        }
        .titleOnScroll(draft.title, after: 96)
        // Hard edges: the close button and the dock sit on solid ground, so
        // rows never show through them while you scroll.
        .scrollEdgeEffectStyle(.hard, for: .all)
        .onChange(of: preview.after, initial: true) { _, plan in
            let fit = plan.map { ProgramFit.check($0, in: context) }
            fitRows =
                fit?.rows.map {
                    FitCheckCard.Row($0.title, detail: $0.detail, status: $0.status.rawValue, fix: $0.fix)
                } ?? []
        }
        .safeAreaBar(edge: .bottom) {
            if proposal.isPending() {
                actions(proposal, draft: draft)
            }
        }
        .aboveGuideCard()
        .sheet(isPresented: $rejecting) {
            RejectSheet(authorName: proposal.authorName) { note in
                book.reject(proposal, note: note)
                rejecting = false
                decided += 1
                dismiss()
            }
        }
    }

    private func header(
        _ proposal: Proposal, record: ProposalRecord, draft: DraftReview, lead: String?
    ) -> some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            ReviewAuthor(.ai(proposal.authorName), name: proposal.authorName, meta: draft.when)
            SceneCard(
                lead ?? "back-squat", title: Text(verbatim: draft.title),
                detail: draft.subtitle.map { Text(verbatim: $0) })
            if !record.reason.isEmpty {
                if case .newProgram = record.payload {
                    // A new program's reason is its overview, not a reply to anything.
                    Text(verbatim: record.reason)
                        .font(.topsetBody).foregroundStyle(Palette.ink)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, Space.s1)
                } else {
                    ReviewQuote(record.reason).padding(.top, Space.s2)
                }
            }
        }
    }

    @ViewBuilder
    private func details(
        of draft: DraftReview, record: ProposalRecord, proposal: Proposal, keyed: ProgramSpec?
    ) -> some View {
        switch record.payload {
        case .newProgram(let spec) where !spec.phases.isEmpty:
            DraftPhases(spec: spec, author: proposal.authorName)
        case .newProgram(let spec):
            VStack(alignment: .leading, spacing: Space.s6) {
                // The keyed plan: a spec as an AI sent it may leave every slot
                // key empty, and rows that share an id draw the first one over and over.
                NewProgramSummary(plan: keyed ?? spec, author: proposal.authorName)
                if let review = draft.review {
                    review.sections(newProgram: true)
                }
            }
        case .programChange:
            if let review = draft.review, !draft.isStale {
                review.sections(clear: draft.clearNote)
            } else {
                ChangeList(diff: record.diff)
            }
        case .sessionAdjustment:
            ChangeList(diff: record.diff)
        }
    }

    private var showsFailure: Binding<Bool> {
        Binding(get: { failure != nil }, set: { if !$0 { failure = nil } })
    }
}

extension ProposalReviewScreen {
    static func text(_ error: ProgramBookError) -> String {
        switch error {
        case .notPending: "This draft was already decided, withdrawn or has expired."
        case .noProgram: "This change is for a program that isn't active on this phone."
        case .doesNotApply: "This change is for an older version of your program. Ask your AI for a fresh one."
        }
    }
}
