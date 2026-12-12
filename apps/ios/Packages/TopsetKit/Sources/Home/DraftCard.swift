import DesignSystem
import Store
import SwiftUI

/// A draft from an AI, waiting for a decision.
struct DraftCard: View {
    let proposal: Proposal
    let onReview: () -> Void

    var body: some View {
        Button(action: onReview) {
            HStack(spacing: Space.s3) {
                Image(systemName: "sparkles")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Palette.accentText)
                    .frame(width: 36, height: 36)
                    .background(Palette.fillControl, in: .circle)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(
                        verbatim: "\(proposal.authorName) sent a \(proposal.kind == .newProgram ? "program" : "change")"
                    )
                    .font(.topsetHeadline).foregroundStyle(Palette.ink)
                    Text(verbatim: "\(proposal.title) · tap to review").font(.topsetFootnote).foregroundStyle(
                        Palette.ink2
                    )
                    .lineLimit(2)
                }
                Spacer(minLength: Space.s2)
                Chevron()
            }
            .padding(Space.s4)
            .homeCard()
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }
}
