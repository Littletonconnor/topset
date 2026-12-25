import Contracts
import DesignSystem
import Foundation
import Store
import SwiftUI

/// The page switched to a friend: everything on it is about them.
extension ExerciseScreen {
    /// The friend the page is on; nil on the lifter's own, and until friends are read.
    var friend: FriendRecord? { friendID.flatMap(people.friend) }

    /// "Justin’s Back Squat"; nil on the lifter's own page.
    var friendTitle: String? {
        guard friendID != nil else { return nil }
        let lift = Catalog.name(exerciseID)
        return friend.map { String(localized: "\($0.firstName)’s \(lift)") } ?? lift
    }

    func friendPage(_ friend: FriendRecord, history: ExerciseHistory) -> some View {
        FriendLiftPage(
            exerciseID: exerciseID, friend: friend, color: people.colors[friend.athleteID] ?? .red, history: history,
            outcome: friendsOutcome
        ) {
            friendsAttempt += 1
        }
    }
}
