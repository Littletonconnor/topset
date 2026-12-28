import Contracts
import Foundation
import Testing

@testable import Friends

@Suite("Someone asks to be friends")
struct FriendAskTextTests {
    private func ask(_ mutual: [String]) -> FriendAskRecord {
        FriendAskRecord(athleteID: "ath_kim", displayName: "Kim Adler", askedAt: .now, mutual: mutual)
    }

    @Test("the card names who asked and the friends they share")
    func card() {
        let kim = ask(["Maya Okafor", "Theo Lind"])
        #expect(FriendAskText.title(kim) == "Kim wants to add you")
        #expect(FriendAskText.know(kim) == "You both know Maya and Theo")
        #expect(FriendAskText.know(ask([])) == nil)
    }

    @Test("the question says what a yes shows, before it is given")
    func detail() {
        #expect(
            FriendAskText.detail(ask(["Maya Okafor"]), sharesWeights: true)
                == "You both know Maya. You’ll see each other’s workouts and weights.")
        #expect(FriendAskText.detail(ask([]), sharesWeights: true).hasPrefix("You’ll see each other’s"))
        #expect(FriendAskText.detail(ask([]), sharesWeights: false).contains("What friends see"))
    }
}
