import DesignSystem
import Store
import SwiftUI

/// What a lifter is told once, before it starts: who sees their weights, and who can find them.
extension WaitingItem {
    /// The next thing to tell, one at a time; nil once they have all been.
    ///
    /// - Parameter more: opens What friends see.
    static func told(
        _ state: FriendsState, _ book: FriendsBook, sync: SyncService, more: @escaping () -> Void
    ) -> WaitingItem? {
        if state.tellsAboutWeights { return .weights(book, sync: sync, more: more) }
        if state.tellsAboutFriendsOfFriends { return .friendsOfFriends(book, sync: sync, more: more) }
        return state.tellsAboutFindPeople ? .findPeople(book, sync: sync, more: more) : nil
    }

    /// Tells a lifter whose weights are still off that friends will see them. A tap on the card opens
    /// What friends see; OK shares them now, and otherwise they show a day after this was on screen.
    private static func weights(_ book: FriendsBook, sync: SyncService, more: @escaping () -> Void) -> WaitingItem {
        WaitingItem(
            id: "friends-weights", title: String(localized: "Friends will see your weights"),
            detail: String(localized: "Every set’s weight and reps, past workouts too"),
            button: String(localized: "OK"),
            picture: .lift("dumbbell-curl"),
            more: more, onSeen: { book.toldAboutWeights() },
            open: {
                book.shareWeights()
                sync.schedule()
            })
    }

    /// Tells the lifter, once, that friends of friends can find them. A tap on the card opens What friends see, where
    /// it can be turned off; OK starts it now, and otherwise it starts a day after this was on screen.
    private static func friendsOfFriends(_ book: FriendsBook, sync: SyncService, more: @escaping () -> Void)
        -> WaitingItem
    {
        WaitingItem(
            id: "friends-of-friends", title: String(localized: "Friends of friends can find you"),
            detail: String(localized: "By name and photo. You say yes first"),
            button: String(localized: "OK"),
            picture: symbol("person.2.fill"),
            more: more, onSeen: { book.toldAboutFriendsOfFriends() },
            open: {
                book.letFriendsOfFriendsFind()
                sync.schedule()
            })
    }

    /// Tells the lifter, once, that everyone can find them by name, the same way.
    private static func findPeople(_ book: FriendsBook, sync: SyncService, more: @escaping () -> Void) -> WaitingItem {
        WaitingItem(
            id: "find-people", title: String(localized: "Lifters can find you by name"),
            detail: String(localized: "They see only your name until you say yes"),
            button: String(localized: "OK"),
            picture: symbol("magnifyingglass"),
            more: more, onSeen: { book.toldAboutFindPeople() },
            open: {
                book.letEveryoneFind()
                sync.schedule()
            })
    }

    private static func symbol(_ name: String) -> WaitingPicture {
        .person { size in
            Image(systemName: name).resizable().scaledToFit()
                .frame(width: size * 0.55)
                .foregroundStyle(Palette.onAccent)
                .frame(width: size, height: size)
                .background(Palette.accent, in: .circle)
                .accessibilityHidden(true)
        }
    }
}
