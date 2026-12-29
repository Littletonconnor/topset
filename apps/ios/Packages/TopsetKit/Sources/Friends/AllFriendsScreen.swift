import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// Every friend, whoever trained last first, pushed from Friends once there are more than its rack holds.
struct AllFriendsScreen: View {
    @Query private var states: [FriendsState]

    var body: some View {
        let state = states.first
        let week = FriendsWeek(tab: state?.tab ?? .empty, own: OwnWeek(), monday: FriendsWeek.monday())
        ScrollView {
            FriendRows(friends: week.friends, colors: week.colors)
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s6)
        }
        .background(Palette.bg)
        .navigationTitle("All friends")
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// Every friend in a list, pushed from Friends.
struct AllFriendsRoute: Hashable {}
