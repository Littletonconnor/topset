import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// You › Friends: where a lifter with no friends finds their link, and
/// anyone finds what friends see. It opens Add friends over You.
struct FriendsRow: View {
    let onOpen: () -> Void

    @Query private var states: [FriendsState]

    var body: some View {
        Button(action: onOpen) {
            HStack {
                SettingsLabel("Friends", verbatimDetail: Self.summary(states.first), symbol: "person.2")
                Spacer(minLength: 0)
                Chevron.likeLinks
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }

    /// "3 friends", or what adding one does.
    static func summary(_ state: FriendsState?) -> String {
        let count = state?.tab.people.filter { !$0.me }.count ?? 0
        switch count {
        case 0: return "Add friends to challenge and compare"
        case 1: return "1 friend"
        default: return "\(count) friends"
        }
    }
}
