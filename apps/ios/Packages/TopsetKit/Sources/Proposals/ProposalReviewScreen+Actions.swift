import DesignSystem
import Foundation
import Store
import SwiftUI
import UIKit

/// The dock: Accept, Edit first and Reject, or for a draft that no longer
/// fits, a way to ask for a fresh one.
extension ProposalReviewScreen {
    func actions(_ proposal: Proposal, draft: DraftReview) -> some View {
        VStack(spacing: Space.s2) {
            if draft.isStale {
                PrimaryButton("Ask \(proposal.authorName) for a fresh one", systemImage: "arrow.up.forward.app") {
                    if let url = AIClientLink.ask(proposal.authorName, prompt: draft.freshPrompt) {
                        openURL(url)
                    } else {
                        UIPasteboard.general.string = draft.freshPrompt
                    }
                }
                SecondaryButton("Reject") { rejecting = true }
            } else {
                PrimaryButton(draft.acceptTitle, systemImage: "checkmark", detail: nil) { accept(proposal) }
                    .practiceRing(.accept)
                HStack(spacing: Space.s2) {
                    if draft.review != nil, proposal.kind != .sessionAdjustment {
                        SecondaryButton("Edit first") { onRoute(.edit(proposalID: proposal.id)) }
                    }
                    SecondaryButton("Reject") { rejecting = true }
                }
                .disabled(practice != nil)
            }
            Text(draft.footer)
                .font(.topsetFootnote)
                .foregroundStyle(Palette.ink2)
                .multilineTextAlignment(.center)
        }
        // The dock stays under half the screen, so the draft above it can be read.
        .inFixedShape()
        .padding(.horizontal, Space.s4)
        .padding(.bottom, Space.s2)
    }

    func accept(_ proposal: Proposal) {
        do {
            try ProgramBook(context: context).accept(proposal)
            decided += 1
            dismiss()
        } catch {
            failure = Self.text(error)
        }
    }
}
