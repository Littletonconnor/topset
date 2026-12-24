import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// Every workout friends shared lately, newest first. Opens from
/// "See all" under Latest, which shows only the first few.
struct LatestScreen: View {
    @Query private var states: [FriendsState]

    private var tab: FriendsTabRecord { states.first?.tab ?? .empty }

    var body: some View {
        let me = tab.people.first { $0.me }
        let colors = FriendsWeek.colors(tab.people)
        ScrollView {
            LazyVStack(alignment: .leading, spacing: Space.s3) {
                ForEach(tab.latest) { workout in
                    FriendWorkoutCard(workout: workout, meID: me?.athleteID, color: colors[workout.athleteID])
                }
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s6)
        }
        .background(Palette.bg)
        .navigationTitle("Latest")
        .navigationBarTitleDisplayMode(.inline)
    }
}
