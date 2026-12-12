import DesignSystem
import Store
import SwiftUI

/// A change from your AI to this program, waiting for a decision.
struct WaitingChange: View {
    let proposal: Proposal
    let onReview: () -> Void

    var body: some View {
        HStack(alignment: .center, spacing: Space.s3) {
            Image(systemName: "sparkles").foregroundStyle(Palette.accentText)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: "Change from \(proposal.authorName)").font(.topsetHeadline).foregroundStyle(Palette.ink)
                Text(verbatim: proposal.title).font(.topsetFootnote).foregroundStyle(Palette.ink2).lineLimit(2)
            }
            Spacer(minLength: Space.s2)
            Button("Review", action: onReview)
                .buttonStyle(.pillProminent)
        }
        .padding(Space.s4)
        .background(Palette.surface1, in: .rect(cornerRadius: Radius.lg))
        .overlay(RoundedRectangle(cornerRadius: Radius.lg).strokeBorder(Palette.accentRing))
    }
}
