import Contracts
import Foundation
import SwiftData

/// Asking friends of friends, answering someone who asked, and being found by them.
extension FriendsBook {
    /// Asks someone in a friend's list or in Find people to be friends. Every list they are on says Asked at once.
    public func ask(_ id: String, at date: Date = .now) {
        for state in Diagnostics.attempt({ try context.fetch(FetchDescriptor<FriendPageState>()) }) ?? [] {
            guard let page = state.page, page.friends?.contains(where: { $0.athleteID == id }) == true else { continue }
            state.apply(page.asking([id]), at: date)
        }
        if let state = state() { state.apply(state.people?.asking([id])) }
        Outbox.enqueue(.askFriend, recordID: id, in: context, at: date)
        commit("friends.ask")
    }

    /// Answers someone who asked. A yes shares what a new friend sees, weights included, as the page they said it on
    /// told them; a no is never announced.
    public func answer(_ ask: FriendAskRecord, yes: Bool, at date: Date = .now) {
        guard let state = state() else { return }
        var tab = state.tab
        tab.asks?.removeAll { $0.athleteID == ask.athleteID }
        state.apply(tab, at: date)
        if yes { shareWeights(at: date) }
        Outbox.enqueue(yes ? .acceptFriendAsk : .declineFriendAsk, recordID: ask.athleteID, in: context, at: date)
        commit("friends.answer")
    }

    /// Lets friends of friends find someone who has been told they can.
    public func letFriendsOfFriendsFind(at date: Date = .now) {
        guard let state = state(), let known = state.knownSharing, known.friendsOfFriends == .untold else { return }
        var sharing = known
        sharing.friendsOfFriends = .on
        setSharing(sharing, at: date)
    }

    /// Notes that the lifter has seen that friends of friends can find them.
    public func toldAboutFriendsOfFriends(at date: Date = .now) {
        guard let state = state(), state.tellsAboutFriendsOfFriends, state.findableToldAt == nil else { return }
        state.findableToldAt = date
        commit("friends.findable-told")
    }

    /// Lets friends of friends find the lifter a day after they were told, whether or not they tapped OK.
    ///
    /// - Returns: Whether there is a change to send.
    public func letFriendsOfFriendsFindOnceTold(at date: Date = .now) -> Bool {
        guard let state = state(), state.tellsAboutFriendsOfFriends, let told = state.findableToldAt,
            date.timeIntervalSince(told) >= Self.notice
        else { return false }
        letFriendsOfFriendsFind(at: date)
        return true
    }
}
