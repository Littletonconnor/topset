import Foundation
import SwiftData
import Testing

@testable import Contracts
@testable import Store

@MainActor
@Suite("Friends of friends")
struct FriendsBookAsksTests {
    let container: ModelContainer
    let book: FriendsBook
    let now = Date(timeIntervalSince1970: 1_798_480_000)

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        book = FriendsBook(context: container.mainContext)
    }

    private var outbox: [String] {
        let entries = (try? container.mainContext.fetch(FetchDescriptor<OutboxEntry>())) ?? []
        return entries.map(\.key).sorted()
    }

    private let kim = FriendAskRecord(athleteID: "ath_kim", displayName: "Kim", askedAt: .now, mutual: ["Riley"])

    private func person(_ id: String, me: Bool = false) -> FriendRecord {
        FriendRecord(athleteID: id, displayName: id, me: me, friendsSince: nil, week: nil)
    }

    /// The lifter with Riley as a friend, Kim asking, and what they share.
    private func seed(_ sharing: FriendSharingRecord?) -> FriendsState {
        let state = FriendsState(at: now)
        container.mainContext.insert(state)
        state.apply(
            FriendsTabRecord(
                people: [person("ath_me", me: true), person("ath_riley")], latest: [], strength: [], asks: [kim]),
            at: now)
        if let sharing { state.apply(sharing) }
        return state
    }

    private func shares(weights: Bool = true, found: FriendSharingRecord.FriendsOfFriends = .untold)
        -> FriendSharingRecord
    {
        FriendSharingRecord(days: true, workouts: true, strength: true, weights: weights, friendsOfFriends: found)
    }

    @Test("Add says Asked at once on every list they are on, and sends once")
    func asks() throws {
        let dana = FriendOfFriendRecord(athleteID: "ath_dana", displayName: "Dana", standing: .stranger)
        let me = FriendOfFriendRecord(athleteID: "ath_me", displayName: "Me", standing: .me)
        for friend in ["ath_riley", "ath_jo"] {
            let page = FriendPageRecord(friend: person(friend), lifts: [], workouts: [], friends: [dana, me])
            container.mainContext.insert(FriendPageState(page, at: now))
        }
        book.ask("ath_dana", at: now)
        book.ask("ath_dana", at: now)
        for friend in ["ath_riley", "ath_jo"] {
            #expect(book.page(of: friend)?.friends?.map(\.standing) == [.asked, .me])
        }
        #expect(outbox == ["ask_friend:ath_dana"])
    }

    @Test("an answer takes the question away, and a yes shares the weights it named")
    func answers() {
        let state = seed(shares(weights: false))
        book.answer(kim, yes: true, at: now)
        #expect(state.tab.asks == [])
        #expect(state.sharing.weights)
        #expect(outbox == ["accept_friend_ask:ath_kim", "put_friend_sharing:me"])
    }

    @Test("a no changes nothing friends see")
    func declines() {
        let state = seed(shares(weights: false))
        book.answer(kim, yes: false, at: now)
        #expect(state.tab.asks == [] && !state.sharing.weights)
        #expect(outbox == ["decline_friend_ask:ath_kim"])
    }

    @Test("nobody finds the lifter until they were told, and OK starts it")
    func told() {
        let state = seed(nil)
        #expect(!state.tellsAboutFriendsOfFriends, "not before the server has said what they share")
        state.apply(shares(weights: false))
        #expect(!state.tellsAboutFriendsOfFriends, "weights are told first")
        state.apply(shares())
        #expect(state.tellsAboutFriendsOfFriends)
        #expect(!book.letFriendsOfFriendsFindOnceTold(at: now), "never before they were told")
        book.letFriendsOfFriendsFind(at: now)
        #expect(state.sharing.friendsOfFriends == .on && !state.tellsAboutFriendsOfFriends)
        #expect(outbox == ["put_friend_sharing:me"])
    }

    @Test("seen without a tap it starts a day later, unless they turned it off")
    func dayLater() {
        let state = seed(shares())
        book.toldAboutFriendsOfFriends(at: now)
        #expect(!book.letFriendsOfFriendsFindOnceTold(at: now.addingTimeInterval(23 * 3600)))
        var off = state.sharing
        off.friendsOfFriends = .off
        book.setSharing(off, at: now)
        #expect(!book.letFriendsOfFriendsFindOnceTold(at: now.addingTimeInterval(48 * 3600)))
        #expect(state.sharing.friendsOfFriends == .off)
        state.apply(shares())
        book.toldAboutFriendsOfFriends(at: now)
        #expect(book.letFriendsOfFriendsFindOnceTold(at: now.addingTimeInterval(24 * 3600)))
        #expect(state.sharing.friendsOfFriends == .on)
    }

    @Test("moving another switch before being told leaves this one unsaid")
    func untouched() throws {
        let sent = try WireFormat.encoder().encode(shares())
        #expect(!String(decoding: sent, as: UTF8.self).contains("friends_of_friends"))
        let back = try WireFormat.decoder().decode(FriendSharingRecord.self, from: sent)
        #expect(back.friendsOfFriends == .untold)
    }
}
