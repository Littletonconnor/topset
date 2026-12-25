import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// Every lift a friend does, the last trained first, from the copy of their page on the phone.
struct FriendLiftsScreen: View {
    @Query private var pages: [FriendPageState]

    init(friendID: String) {
        _pages = Query(filter: #Predicate<FriendPageState> { $0.id == friendID })
    }

    var body: some View {
        let page = pages.first?.page
        ScrollView {
            if let page, let lifts = page.trained {
                LazyVStack(spacing: 0) {
                    ForEach(lifts, id: \.exerciseID) { lift in
                        if lift.exerciseID != lifts.first?.exerciseID { Divider().padding(.leading, 72) }
                        FriendLiftRow(lift: lift, friend: page.friend)
                    }
                }
                .cardSurface()
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s6)
            }
        }
        .background(Palette.bg)
        .navigationTitle(Text("\(page?.friend.firstName ?? "")’s lifts"))
        .navigationBarTitleDisplayMode(.inline)
    }
}
