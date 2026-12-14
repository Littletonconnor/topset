import DesignSystem
import Foundation
import Store
import SwiftUI

/// A draft from an AI on the Programs tab: the full proposal card, with the
/// facts on the meta line and the AI's reason under them.
struct ProposalRow: View {
    let proposal: Proposal
    let onReview: () -> Void

    var body: some View {
        ProposalCard(
            .full, author: proposal.authorName, kind: proposal.cardKind, title: proposal.cardTitle,
            meta: proposal.cardMeta, reason: proposal.reason,
            time: ProgramTimeline.when(proposal.createdAt, now: .now, calendar: .current), onReview: onReview)
    }
}
