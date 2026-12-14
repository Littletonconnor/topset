import DesignSystem
import Store
import SwiftUI

/// A draft from an AI, waiting for a decision: the compact proposal card.
struct DraftCard: View {
    let proposal: Proposal
    let onReview: () -> Void

    var body: some View {
        ProposalCard(
            .compact, author: proposal.authorName, kind: proposal.cardKind, title: proposal.cardTitle,
            onReview: onReview)
    }
}
