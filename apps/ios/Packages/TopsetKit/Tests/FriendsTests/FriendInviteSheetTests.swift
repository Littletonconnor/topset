import Contracts
import Testing

@testable import Friends

@MainActor
@Suite("What adding a friend says is shared")
struct FriendInviteSheetTests {
    @Test("weights are named before the tap that shares them")
    func weights() {
        #expect(FriendInviteSheet.detail(sharesWeights: true).contains("workouts and weights"))
        #expect(FriendInviteSheet.detail(sharesWeights: false).contains("What friends see"))
    }

    @Test("the link says weights show unless strength is known to be off")
    func link() {
        var sharing = FriendSharingRecord(days: true, workouts: true, strength: true, weights: true)
        #expect(AddFriendsSheet.linkNote(nil).contains("workouts and weights"))
        #expect(AddFriendsSheet.linkNote(sharing).contains("workouts and weights"))
        sharing.weights = false
        #expect(AddFriendsSheet.linkNote(sharing).contains("workouts and weights"))
        sharing.strength = false
        #expect(!AddFriendsSheet.linkNote(sharing).contains("weights"))
    }
}
