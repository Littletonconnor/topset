import Contracts
import DesignSystem
import SwiftUI

/// A friend's newest workouts on their page, and the way to the rest of the three months.
struct FriendWorkoutsSection: View {
    let friendID: String
    /// Newest first.
    let workouts: [FriendWorkoutRecord]

    static let shown = 3

    var body: some View {
        if !workouts.isEmpty {
            VStack(alignment: .leading, spacing: Space.s3) {
                SectionLabel("Workouts")
                VStack(spacing: 0) {
                    ForEach(workouts.prefix(Self.shown)) { workout in
                        if workout.id != workouts.first?.id { Divider().padding(.leading, Space.s4) }
                        FriendWorkoutRow(workout: workout)
                    }
                    if workouts.count > Self.shown {
                        Divider().padding(.leading, Space.s4)
                        SeeAllRow(
                            title: String(localized: "All workouts"), route: FriendWorkoutsRoute(friendID: friendID))
                    }
                }
                .cardSurface()
            }
        }
    }
}
