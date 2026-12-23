import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// Every workout friends shared lately, newest first, with Cheer. Opens from
/// "See all" under Latest, which shows only the first few.
struct LatestScreen: View {
    let sync: SyncService

    @Environment(\.modelContext) private var context
    @Query private var states: [FriendsState]
    @State private var cheers = 0

    private var tab: FriendsTabRecord { states.first?.tab ?? .empty }

    var body: some View {
        let me = tab.people.first { $0.me }
        let colors = FriendsWeek.colors(tab.people)
        ScrollView {
            LazyVStack(alignment: .leading, spacing: Space.s3) {
                ForEach(tab.latest) { workout in
                    FriendWorkoutCard(workout: workout, meID: me?.athleteID, color: colors[workout.athleteID]) {
                        cheer(workout, me: me)
                    }
                }
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s6)
        }
        .background(Palette.bg)
        .navigationTitle("Latest")
        .navigationBarTitleDisplayMode(.inline)
        .cue(.lightTap, trigger: cheers)
    }

    private func cheer(_ workout: FriendWorkoutRecord, me: FriendRecord?) {
        guard let me else { return }
        if !workout.cheered { cheers += 1 }
        FriendsBook(context: context).toggleCheer(
            workout, me: CheererRecord(athleteID: me.athleteID, displayName: me.displayName))
        sync.schedule()
    }
}
