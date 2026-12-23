import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// Lifts compared with friends: every Strength card, opened from the Friends
/// tab so the tab itself stays short.
struct StrengthScreen: View {
    /// The lifter's own sex, for the line on what their level waits on.
    let sex: String?

    @Query private var states: [FriendsState]

    var body: some View {
        ScrollView {
            let tab = states.first?.tab ?? .empty
            FriendsStrengthSection(boards: tab.strength, sex: sex, colors: FriendsWeek.colors(tab.people))
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s6)
        }
        .background(Palette.bg)
        .navigationTitle("Strength")
        .navigationBarTitleDisplayMode(.inline)
    }
}
