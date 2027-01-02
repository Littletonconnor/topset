import Foundation
import SwiftData
import Testing

@testable import Contracts
@testable import Store

@MainActor
@Suite("Find people")
struct FriendsBookFindPeopleTests {
    let container: ModelContainer
    let book: FriendsBook
    let state: FriendsState
    let now = Date(timeIntervalSince1970: 1_798_480_000)
    let sam = FindPeopleRecord.Person(athleteID: "ath_sam", name: "Sam R.")
    let riley = FindPeopleRecord.Person(athleteID: "ath_riley", name: "Riley", standing: .friend)

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        book = FriendsBook(context: container.mainContext)
        state = FriendsState(at: now)
        container.mainContext.insert(state)
        state.apply(FindPeopleRecord(lifters: 9, people: [riley, sam], toCome: 2))
    }

    private var outbox: [String] {
        let entries = (try? container.mainContext.fetch(FetchDescriptor<OutboxEntry>())) ?? []
        return entries.map(\.key).sorted()
    }

    private func shares(listed: FriendSharingRecord.Found = .untold) -> FriendSharingRecord {
        FriendSharingRecord(
            days: true, workouts: true, strength: true, weights: true, friendsOfFriends: .on, listed: listed)
    }

    @Test("Add says Asked at once and sends once; a friend stays a friend")
    func asks() {
        let version = state.version
        book.ask("ath_sam", at: now)
        book.ask("ath_sam", at: now)
        #expect(state.people?.people.map(\.standing) == [.friend, .asked])
        #expect(state.lifters == 9 && state.version == version + 1)
        #expect(outbox == ["ask_friend:ath_sam"])
    }

    @Test("hiding someone takes their name away and lists them under Blocked by the name they had")
    func hides() {
        book.block("ath_sam", at: now)
        #expect(state.people?.people == [riley])
        #expect(state.tab.blocked == [BlockedLifterRecord(athleteID: "ath_sam", displayName: "Sam R.")])
        #expect(outbox == ["block_friend:ath_sam"])
    }

    @Test("the server's list keeps what this phone changed and hasn't sent")
    func waits() async {
        book.ask("ath_sam", at: now)
        book.block("ath_dana", at: now)
        book.report("ath_lee", reason: .name, at: now)
        let latest = ["ath_dana", "ath_lee", "ath_sam"].map { FindPeopleRecord.Person(athleteID: $0, name: $0) }
        let engine = SyncEngine(modelContainer: container)
        let kept = await engine.withChangesWaiting(FindPeopleRecord(lifters: 9, people: latest, toCome: 2))
        #expect(kept.people == [.init(athleteID: "ath_sam", name: "ath_sam", standing: .asked)])
        #expect(kept.lifters == 9 && kept.toCome == 2)
    }

    @Test("a lifter with no friends is told once, and OK lists them")
    func told() {
        #expect(!state.tellsAboutFindPeople, "not before the server has said what they share")
        state.apply(shares())
        #expect(state.tellsAboutFindPeople)
        #expect(!book.letEveryoneFindOnceTold(at: now), "never before they were told")
        book.letEveryoneFind(at: now)
        #expect(state.sharing.listed == .on && !state.tellsAboutFindPeople)
        #expect(outbox == ["put_friend_sharing:me"])
    }

    @Test("seen without a tap it starts a day later, unless they turned it off")
    func dayLater() {
        state.apply(shares())
        book.toldAboutFindPeople(at: now)
        #expect(!book.letEveryoneFindOnceTold(at: now.addingTimeInterval(23 * 3600)))
        #expect(state.sharing.listed == .untold)
        #expect(book.letEveryoneFindOnceTold(at: now.addingTimeInterval(24 * 3600)))
        #expect(state.sharing.listed == .on)
        book.setSharing(shares(listed: .off), at: now)
        #expect(!book.letEveryoneFindOnceTold(at: now.addingTimeInterval(48 * 3600)))
        #expect(state.sharing.listed == .off)
    }

    @Test("nobody is told while it is off for them, and weights and friends of friends are told first")
    func order() {
        state.apply(shares())
        state.apply(nil as FindPeopleRecord?)
        #expect(!state.tellsAboutFindPeople && state.lifters == nil)
        state.apply(FindPeopleRecord(lifters: 9, people: []))
        let friend = FriendRecord(
            athleteID: "ath_riley", displayName: "Riley", me: false, friendsSince: nil, week: nil)
        state.apply(FriendsTabRecord(people: [friend], latest: [], strength: []), at: now)
        var sharing = shares()
        sharing.friendsOfFriends = .untold
        state.apply(sharing)
        #expect(state.tellsAboutFriendsOfFriends && !state.tellsAboutFindPeople)
    }

    @Test("moving another switch before being told leaves this one unsaid, and a choice is sent")
    func sent() throws {
        let untold = try WireFormat.encoder().encode(shares())
        #expect(!String(decoding: untold, as: UTF8.self).contains("listed"))
        let off = try WireFormat.encoder().encode(shares(listed: .off))
        #expect(try WireFormat.decoder().decode(FriendSharingRecord.self, from: off).listed == .off)
    }
}
