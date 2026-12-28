import Contracts
import Foundation

/// The lines about someone who asked to be the lifter's friend.
enum FriendAskText {
    /// "Sam wants to add you".
    static func title(_ ask: FriendAskRecord) -> String {
        String(localized: "\(FriendsText.firstName(ask.displayName)) wants to add you")
    }

    /// "You both know Maya, Jo and Riley"; nil when the friend they came through has gone.
    static func know(_ ask: FriendAskRecord) -> String? {
        FriendsText.everyone(ask.mutual.map(FriendsText.firstName)).map { String(localized: "You both know \($0)") }
    }

    /// Under the question: who you share, then what a yes shows each of you.
    static func detail(_ ask: FriendAskRecord, sharesWeights: Bool) -> String {
        let shares =
            sharesWeights
            ? String(localized: "You’ll see each other’s workouts and weights.")
            : String(localized: "They’ll see what you chose in What friends see, and you’ll see what they share.")
        return know(ask).map { "\($0). \(shares)" } ?? shares
    }
}
