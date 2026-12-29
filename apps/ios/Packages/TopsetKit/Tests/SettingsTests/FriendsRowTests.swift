import Contracts
import Foundation
import Testing

@testable import Settings
@testable import Store

@MainActor
@Suite("You › Friends row")
struct FriendsRowTests {
    private func person(_ id: String, me: Bool = false) throws -> FriendRecord {
        let json = #"{"athlete_id":"\#(id)","display_name":"\#(id)","me":\#(me),"friends_since":null,"week":null}"#
        return try WireFormat.decoder().decode(FriendRecord.self, from: Data(json.utf8))
    }

    @Test("it counts friends, and says nothing with none")
    func value() throws {
        #expect(FriendsRow.value(nil) == nil)
        let state = FriendsState(at: .now)
        state.apply(
            FriendsTabRecord(people: [try person("ath_me", me: true), try person("ath_a")], latest: [], strength: []),
            at: .now)
        #expect(FriendsRow.value(state) == "1")
        state.apply(
            FriendsTabRecord(
                people: [try person("ath_me", me: true), try person("ath_a"), try person("ath_b")], latest: [],
                strength: []),
            at: .now)
        #expect(FriendsRow.value(state) == "2")
    }
}
