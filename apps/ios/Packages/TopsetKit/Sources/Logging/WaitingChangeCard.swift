import DesignSystem
import Store
import SwiftData
import SwiftUI

/// Your AI's change to today, waiting at the top of the workout: "ChatGPT
/// changed today · Lighter day". Review opens it; once you accept, the sets
/// you haven't logged change in place. Nothing shows without one.
///
/// Equatable on the day alone, so logging a set doesn't run its body: it runs
/// when the day or the pending drafts change, never per set (RFC 0008).
struct WaitingChangeCard: View, Equatable {
    /// The workout's date and program day.
    let localDate: String
    let dayKey: String?
    let onReview: (_ proposalID: String) -> Void

    nonisolated static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.localDate == rhs.localDate && lhs.dayKey == rhs.dayKey
    }

    @Query(ProgramQuery.pendingProposals()) private var proposals: [Proposal]
    /// Worked out when the pending drafts, the day or an expiry change:
    /// `adjusts` decodes each draft.
    @State private var waiting: Proposal?

    var body: some View {
        // A real view either way, so the task below always runs: an empty
        // Group would drop it. The empty one gives back its list spacing.
        ZStack {
            if let proposal = waiting {
                card(proposal)
            } else {
                Color.clear.frame(height: 0).padding(.bottom, -Space.s3)
            }
        }
        .task(id: inputs) {
            find()
            // A draft that expires while the workout is open leaves on its own.
            guard let expires = waiting?.expiresAt else { return }
            try? await Task.sleep(for: .seconds(max(expires.timeIntervalSinceNow, 0)))
            if !Task.isCancelled { find() }
        }
    }

    /// Everything `waiting` reads: each draft's id, status, contents and expiry, and the day.
    private var inputs: [String] {
        proposals.flatMap { [$0.id, "\($0.status)", "\($0.revision)", "\($0.expiresAt.timeIntervalSince1970)"] }
            + [localDate, dayKey ?? ""]
    }

    private func find() {
        waiting = proposals.first { $0.isPending() && $0.adjusts(localDate: localDate, dayKey: dayKey) }
    }

    private func card(_ proposal: Proposal) -> some View {
        Button {
            onReview(proposal.id)
        } label: {
            HStack(spacing: Space.s3) {
                AIMark(client: proposal.authorName.lowercased(), size: 36)
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: "\(proposal.authorName) changed today")
                        .font(.topsetHeadline)
                        .foregroundStyle(Palette.ink)
                    Text(verbatim: proposal.title)
                        .font(.topsetFootnote)
                        .foregroundStyle(Palette.ink2)
                        .lineLimit(2)
                }
                Spacer(minLength: Space.s2)
                Text("Review")
                    .font(.topsetCallout.weight(.semibold))
                    .foregroundStyle(Palette.accentText)
            }
            .padding(Space.s4)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Palette.surface1, in: .rect(cornerRadius: Radius.lg))
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityHint(Text("Opens the change. Your sets change only once you accept."))
    }
}
