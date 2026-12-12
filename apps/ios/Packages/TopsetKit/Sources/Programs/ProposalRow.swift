import Contracts
import DesignSystem
import Foundation
import Store
import SwiftUI

/// A draft from an AI, with the one action it needs.
struct ProposalRow: View {
    let proposal: Proposal
    let onReview: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            SectionLabel(verbatim: label, accent: true)
            Text(verbatim: proposal.title).font(.topsetHeadline).foregroundStyle(Palette.ink)
            Text(verbatim: proposal.reason).font(.topsetFootnote).foregroundStyle(Palette.ink2).lineLimit(2)
            Button("Review", action: onReview)
                .buttonStyle(.pillProminent)
        }
        .padding(.vertical, Space.s2)
    }

    private var label: String {
        switch proposal.kind {
        case .newProgram: "New program · from \(proposal.authorName) · draft"
        case .programChange: "Change from \(proposal.authorName)"
        case .sessionAdjustment: "Today's workout · from \(proposal.authorName)"
        }
    }
}
