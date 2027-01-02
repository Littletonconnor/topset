import DesignSystem
import Store
import SwiftData
import SwiftUI

/// You › Find people, with how many lifters use Topset. It isn't there until the phone has the list.
struct FindPeopleRow: View {
    @Query private var states: [FriendsState]

    var body: some View {
        if let lifters = states.first?.lifters {
            NavigationLink(value: SettingsPage.people) {
                YouRow("Find people", value: Self.value(lifters), symbol: "magnifyingglass")
            }
        }
    }

    /// "214 lifters".
    static func value(_ lifters: Int) -> String {
        lifters == 1 ? String(localized: "1 lifter") : String(localized: "\(lifters.formatted()) lifters")
    }
}
