import Contracts
import DesignSystem
import Store
import SwiftUI

/// Why there are no buttons: the draft was decided or ran out.
struct StatusNote: View {
    let proposal: Proposal

    var body: some View {
        ReviewNotice(.clear, title: String(localized: text))
    }

    private var text: String.LocalizationValue {
        switch proposal.status {
        case .accepted: "You accepted this. Undo it from your program’s ⋯ › Change log."
        case .rejected: "You rejected this. Undo it from your program’s ⋯ › Change log."
        case .superseded: "A newer draft from the same AI replaced this one."
        case .stale: "Your program changed since this was drafted."
        case .withdrawn: "The AI withdrew this draft."
        case .expired, .pending: "This draft expired."
        }
    }
}
