import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI

/// "Edit before accepting": an AI's draft in the plan editor. Accepting from
/// here keeps the edits and marks the version "edited by you".
public struct ProposalEditorScreen: View {
    @Query private var proposals: [Proposal]

    public init(proposalID: String) {
        _proposals = Query(filter: #Predicate<Proposal> { $0.id == proposalID })
    }

    public var body: some View {
        if let proposal = proposals.first {
            EditProgramScreen(proposal: proposal)
        } else {
            EmptyPage(
                "front-rack-carry", title: Text("This draft was withdrawn"),
                detail: Text("Your program is as you left it, in Programs."))
        }
    }
}
