import Contracts
import DesignSystem
import Store
import SwiftUI

extension WaitingItem {
    /// "Sam wants to add you", which opens the question.
    static func friendAsk(_ ask: FriendAskRecord, open: @escaping () -> Void) -> WaitingItem {
        WaitingItem(
            id: "friend-ask-\(ask.athleteID)-\(Int(ask.askedAt.timeIntervalSince1970))",
            title: FriendAskText.title(ask),
            detail: FriendAskText.found(ask),
            button: String(localized: "See request"),
            picture: .person { FriendFace(id: ask.athleteID, name: ask.displayName, size: $0, color: .blue) },
            open: open)
    }
}
