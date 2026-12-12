import DesignSystem
import Store
import SwiftData
import SwiftUI

/// Your AI's change to today, waiting at the top of the workout: "ChatGPT
/// changed today · Lighter day". Review opens it; once you accept, the sets
/// you haven't logged change in place. Nothing shows without one.
struct WaitingChangeCard: View {
    /// The workout's date and program day.
    let localDate: String
    let dayKey: String?
    let onReview: (_ proposalID: String) -> Void

    @Query(ProgramQuery.pendingProposals()) private var proposals: [Proposal]
    /// Worked out when the pending drafts change, never per redraw: `adjusts`
    /// decodes each draft, and the workout redraws on every set.
    @State private var waiting: Proposal?

    var body: some View {
        Group {
            if let proposal = waiting { card(proposal) }
        }
        .onChange(of: proposals.map(\.id), initial: true) {
            waiting = proposals.first { $0.isPending() && $0.adjusts(localDate: localDate, dayKey: dayKey) }
        }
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
