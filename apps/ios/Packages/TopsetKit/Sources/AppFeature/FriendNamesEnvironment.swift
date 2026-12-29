import Contracts
import Store
import SwiftData
import SwiftUI

/// Tells friends who share a first name apart on every screen. Read here from the lifter's own friends, so the made-up
/// ones in a practice workout never change what theirs are called.
struct FriendNamesEnvironment: ViewModifier {
    @Query private var states: [FriendsState]

    func body(content: Content) -> some View {
        content.onChange(of: states.first?.version, initial: true) {
            FriendNamesSetting.shared.names = FriendNames(friendsIn: states.first?.tab.people ?? [])
        }
    }
}

extension View {
    /// Every friend's short name reads the lifter's friends from here.
    func friendNames() -> some View { modifier(FriendNamesEnvironment()) }
}
