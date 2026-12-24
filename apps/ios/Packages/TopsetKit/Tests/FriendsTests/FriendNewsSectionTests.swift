import Testing

@testable import Contracts
@testable import Friends

@MainActor
@Suite("The friends list")
struct FriendNewsSectionTests {
    private func friends(_ count: Int) -> [FriendNews] {
        (0..<count).map {
            FriendNews(
                friend: FriendRecord(athleteID: "f\($0)", displayName: "Friend", me: false), workout: nil)
        }
    }

    @Test("ten friends show the first four, and one more than fits is shown rather than hidden")
    func first() {
        #expect(FriendNewsSection.first(friends(10)).count == 4)
        #expect(FriendNewsSection.first(friends(5)).count == 5)
        #expect(FriendNewsSection.first(friends(1)).count == 1)
    }
}
