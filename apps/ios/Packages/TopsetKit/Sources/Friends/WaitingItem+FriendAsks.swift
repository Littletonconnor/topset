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
            detail: FriendAskText.know(ask) ?? String(localized: "You’ll see each other’s workouts"),
            button: String(localized: "See request"),
            picture: .person { FriendFace(id: ask.athleteID, name: ask.displayName, size: $0, color: .blue) },
            open: open)
    }

    /// Tells the lifter, once, that friends of friends can find them. A tap on the card opens What friends see, where
    /// it can be turned off; OK starts it now, and otherwise it starts a day after this was on screen.
    static func friendsOfFriends(_ book: FriendsBook, sync: SyncService, more: @escaping () -> Void) -> WaitingItem {
        WaitingItem(
            id: "friends-of-friends", title: String(localized: "Friends of friends can find you"),
            detail: String(localized: "By name and photo. You say yes first"),
            button: String(localized: "OK"),
            picture: .person { size in
                Image(systemName: "person.2.fill").resizable().scaledToFit()
                    .frame(width: size * 0.55)
                    .foregroundStyle(Palette.onAccent)
                    .frame(width: size, height: size)
                    .background(Palette.accent, in: .circle)
                    .accessibilityHidden(true)
            },
            more: more, onSeen: { book.toldAboutFriendsOfFriends() },
            open: {
                book.letFriendsOfFriendsFind()
                sync.schedule()
            })
    }
}
