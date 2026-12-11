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
            HStack(spacing: Space.s2) {
                SecondaryButton(proposal.kind == .newProgram ? "Decline" : "Reject") {
                    ProgramBook(context: context).reject(proposal)
                    decided += 1
                    dismiss()
                }
                if canEdit, proposal.kind != .sessionAdjustment {
                    SecondaryButton("Edit") { onRoute(.edit(proposalID: proposal.id)) }
                }
            }
            PrimaryButton(proposal.kind == .newProgram ? "Accept and start" : "Accept", systemImage: "checkmark") {
                accept(proposal)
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

/// Kind, author and time, the title, and what it applies to.
private struct ReviewHeader: View {
    let proposal: Proposal
    let record: ProposalRecord
    let before: ProgramSpec?

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            HStack(spacing: Space.s2) {
                Text(verbatim: kind)
                    .font(.topsetLabel).textCase(.uppercase).tracking(0.96)
                    .foregroundStyle(Palette.onAccent)
                    .padding(.horizontal, Space.s2).padding(.vertical, 2)
                    .background(Palette.accent, in: .capsule)
                Text(
                    verbatim:
                        "\(proposal.authorName) · \(proposal.createdAt.formatted(.dateTime.day().month(.abbreviated).hour().minute()))"
                )
                .font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
            Text(verbatim: headline).font(.topsetTitle2).foregroundStyle(Palette.ink)
            if let subtitle {
                Text(verbatim: subtitle).font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
        }
        .padding(.top, Space.s2)
    }

    private var kind: String {
        switch proposal.kind {
        case .newProgram: "Draft"
        case .programChange: "Change"
        case .sessionAdjustment: "Today"
        }
    }

    private var headline: String {
        if case .newProgram(let spec) = record.payload { return spec.name }
        return record.title
    }

    private var subtitle: String? {
        switch record.payload {
        case .newProgram(let spec):
            return "New program · \(spec.weeks) weeks · \(spec.days.count) days a week"
        case .programChange:
            guard let before else { return nil }
            let from = record.diff.fromVersion.map { "version \($0)" }
            let to = record.diff.toVersion.map { "\($0)" }
            return [before.name, [from, to].compactMap { $0 }.joined(separator: " → ")]
                .filter { !$0.isEmpty }.joined(separator: " · ")
        case .sessionAdjustment(let adjustment):
            return "One workout only · \(adjustment.date)"
        }
    }
}

/// The AI's reason, in its own words.
private struct WhyCard: View {
    let reason: String
    let isNewProgram: Bool

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: Space.s2) {
                SectionLabel(isNewProgram ? "Why this plan" : "Why", accent: true)
                Text(verbatim: reason).font(.topsetBody).foregroundStyle(Palette.ink)
            }
        }
    }
}

/// Exactly what changes, grouped by where, as the server worked it out.
private struct ChangeList: View {
    let diff: ProposalDiff

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s4) {
            ForEach(groups, id: \.location) { group in
                VStack(alignment: .leading, spacing: Space.s2) {
                    SectionLabel(verbatim: group.location)
                    VStack(alignment: .leading, spacing: Space.s2) {
                        ForEach(Array(group.items.enumerated()), id: \.offset) { _, item in
                            row(item)
                        }
                    }
                    .padding(Space.s4)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Palette.surface1, in: .rect(cornerRadius: Radius.lg))
                }
            }
            if let unchanged = diff.unchanged {
                Text(verbatim: unchanged).font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
        }
    }

    @ViewBuilder
    private func row(_ item: DiffItem) -> some View {
        switch item.kind {
        case .added, .dayAdded: ChangeRow(.added, from: nil, to: item.to)
        case .removed, .dayRemoved, .skipped: ChangeRow(.removed, from: item.from, to: nil)
        default: ChangeRow(.changed, from: item.from, to: item.to)
        }
    }

    private var groups: [(location: String, items: [DiffItem])] {
        var groups: [(location: String, items: [DiffItem])] = []
        for item in diff.items {
            if let index = groups.firstIndex(where: { $0.location == item.location }) {
                groups[index].items.append(item)
            } else {
                groups.append((item.location, [item]))
            }
        }
        return groups
    }
}

/// A new program's week and starting weights.
private struct NewProgramSummary: View {
    let plan: ProgramSpec

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s6) {
            VStack(alignment: .leading, spacing: Space.s2) {
                SectionLabel(verbatim: "Each week\(deloadText)")
                VStack(spacing: 0) {
                    ForEach(plan.days) { day in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: day.name).font(.topsetHeadline).foregroundStyle(Palette.ink)
                            Text(verbatim: dayLine(day)).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                                .lineLimit(2)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(Space.s4)
                        if day.id != plan.days.last?.id { Divider().padding(.leading, Space.s4) }
                    }
                }
                .background(Palette.surface1, in: .rect(cornerRadius: Radius.lg))
            }
            if !starting.isEmpty {
                VStack(alignment: .leading, spacing: Space.s2) {
                    SectionLabel("Starting weights")
                    VStack(spacing: 0) {
                        ForEach(starting) { prescription in
                            HStack(spacing: Space.s3) {
                                ExerciseIcon(prescription.exerciseID, size: 32)
                                Text(verbatim: Catalog.name(prescription.exerciseID))
                                    .font(.topsetCallout).foregroundStyle(Palette.ink).lineLimit(1)
                                Spacer(minLength: Space.s2)
                                Text(verbatim: PlanText.line(prescription))
                                    .font(.topsetFootnote).monospacedDigit().foregroundStyle(Palette.ink2)
                            }
                            .padding(.horizontal, Space.s4)
                            .padding(.vertical, Space.s3)
                        }
                    }
                    .background(Palette.surface1, in: .rect(cornerRadius: Radius.lg))
                    Text("Picked from your recent sets. Change any of them before accepting.")
                        .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
            }
        }
    }

    private var deloadText: String {
        guard let weeks = plan.deload?.weeks, !weeks.isEmpty else { return "" }
        return " · \(PlanText.deload(plan.deload).lowercased()) is a deload"
    }

    /// "Wed · Bench Press, Incline Press, Cable Fly…".
    private func dayLine(_ day: ProgramDay) -> String {
        let names = day.prescriptions.prefix(3).map { Catalog.name($0.exerciseID) }.joined(separator: ", ")
        let more = day.prescriptions.count > 3 ? "…" : ""
        return [day.weekday?.short, names + more].compactMap { $0 }.joined(separator: " · ")
    }

    /// The first loaded exercise of each day: the big lifts.
    private var starting: [Prescription] {
        plan.days.compactMap { day in day.prescriptions.first { $0.target.loadLb != nil } }
    }
}

/// Why there are no buttons: the draft was decided or ran out.
private struct StatusNote: View {
    let proposal: Proposal

    var body: some View {
        Label(text, systemImage: "info.circle")
            .font(.topsetFootnote)
            .foregroundStyle(Palette.ink2)
    }

    private var text: LocalizedStringKey {
        switch proposal.status {
        case .accepted: "You accepted this. Undo it from the change log."
        case .rejected: "You rejected this. Undo it from the change log."
        case .superseded: "A newer draft from the same AI replaced this one."
        case .stale: "Your program changed since this was drafted."
        case .withdrawn: "The AI withdrew this draft."
        case .expired, .pending: "This draft expired."
        }
    }
}
