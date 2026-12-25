import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// Every workout a friend did in the last three months, newest first, from the copy of their page on the phone.
struct FriendWorkoutsScreen: View {
    @Query private var pages: [FriendPageState]

    init(friendID: String) {
        _pages = Query(filter: #Predicate<FriendPageState> { $0.id == friendID })
    }

    var body: some View {
        let page = pages.first?.page
        ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(page?.workouts ?? []) { workout in
                    if workout.id != page?.workouts.first?.id { Divider().padding(.leading, Space.s4) }
                    FriendWorkoutRow(workout: workout)
                }
            }
            .cardSurface()
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s6)
        }
        .background(Palette.bg)
        .navigationTitle(Text("\(page?.friend.firstName ?? "")’s workouts"))
        .navigationBarTitleDisplayMode(.inline)
    }
}
