import Contracts
import DesignSystem
import SwiftUI

/// The lifts a friend trained last on their page, and the way to all of them.
struct FriendLiftsSection: View {
    let friend: FriendRecord
    /// The last trained first.
    let lifts: [TrainedLiftRecord]

    static let shown = 4

    var body: some View {
        if !lifts.isEmpty {
            VStack(alignment: .leading, spacing: Space.s3) {
                SectionLabel("Lifts")
                VStack(spacing: 0) {
                    ForEach(lifts.prefix(Self.shown), id: \.exerciseID) { lift in
                        if lift.exerciseID != lifts.first?.exerciseID { Divider().padding(.leading, 72) }
                        FriendLiftRow(lift: lift, friend: friend)
                    }
                    if lifts.count > Self.shown {
                        Divider().padding(.leading, Space.s4)
                        SeeAllRow(
                            title: String(localized: "All \(lifts.count) lifts"),
                            route: FriendLiftsRoute(friendID: friend.athleteID))
                    }
                }
                .cardSurface()
            }
        }
    }
}
