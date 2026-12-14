import DesignSystem
import Store
import SwiftUI

/// A change from your AI to this program, waiting for a decision: the
/// compact proposal card.
struct WaitingChange: View {
    let proposal: Proposal
    let onReview: () -> Void

    var body: some View {
        ProposalCard(
            .compact, author: proposal.authorName, kind: proposal.cardKind, title: proposal.cardTitle,
            onReview: onReview)
    }
}
