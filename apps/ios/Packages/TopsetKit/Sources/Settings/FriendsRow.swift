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
            YouRow("Friends", value: Self.value(states.first), symbol: "person.2")
        }
    }

    /// How many there are; nil with none.
    static func value(_ state: FriendsState?) -> String? {
        let count = state?.tab.people.filter { !$0.me }.count ?? 0
        return count > 0 ? count.formatted() : nil
    }
}
