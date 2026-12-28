import DesignSystem
import Store
import SwiftUI

/// The leaderboard, pushed from Friends, Today and a trophy just won.
struct LeaderboardRoute: Hashable {}

/// One lifter's trophies.
struct TrophyShelfRoute: Hashable {
    let personID: String
}

/// One record with everyone ranked.
struct RecordRoute: Hashable {
    let recordID: String
}

/// Every new best on the leaderboard.
struct LatestBestsRoute: Hashable {}

/// The lifter beside one friend.
struct BesideRoute: Hashable {
    let friendID: String
}

/// What the leaderboard's own buttons start; nil where nothing can be started from.
struct LeaderStarts {
    var workout: (() -> Void)?
    var run: (() -> Void)?
}

/// The leaderboard and every page it opens, for every stack that shows it.
struct LeaderDestinations: ViewModifier {
    let sync: SyncService
    var starts = LeaderStarts()

    func body(content: Content) -> some View {
        content
            .navigationDestination(for: LeaderboardRoute.self) { _ in
                LeaderboardScreen(sync: sync, starts: starts).timed(as: .leaderboard)
            }
            .navigationDestination(for: TrophyShelfRoute.self) {
                TrophyShelfScreen(personID: $0.personID, sync: sync).timed(as: .trophies)
            }
            .navigationDestination(for: RecordRoute.self) {
                RecordScreen(recordID: $0.recordID, sync: sync, onRun: starts.run).timed(as: .record)
            }
            .navigationDestination(for: LatestBestsRoute.self) { _ in LatestBestsScreen().timed(as: .latestBests) }
            .navigationDestination(for: BesideRoute.self) {
                BesideScreen(friendID: $0.friendID, sync: sync).timed(as: .beside)
            }
    }
}
