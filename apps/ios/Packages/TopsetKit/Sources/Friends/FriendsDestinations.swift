import DesignSystem
import Store
import SwiftUI

/// A friend's page, pushed from a row on the tab.
struct FriendPageRoute: Hashable {
    let friendID: String
}

/// Every screen Friends pushes from Home: Friends itself, a friend's page, a
/// challenge, the links at its foot and one lift's board.
struct FriendsDestinations: ViewModifier {
    let sync: SyncService
    let onSignIn: () -> Void
    let onTrackRun: () -> Void
    let onStartWorkout: () -> Void
    let sex: String?

    func body(content: Content) -> some View {
        content
            .navigationDestination(for: FriendsScreenRoute.self) { _ in FriendsScreen(sync: sync, onSignIn: onSignIn) }
            .navigationDestination(for: TrailRoute.self) { _ in TrailScreen(sync: sync, onStart: onTrackRun) }
            .navigationDestination(for: FriendPageRoute.self) { route in
                FriendPageScreen(friendID: route.friendID, sync: sync)
            }
            .navigationDestination(for: RaceRoute.self) { route in
                RaceScreen(
                    raceID: route.raceID, sync: sync, onTrackRun: onTrackRun, onStartWorkout: onStartWorkout)
            }
            .navigationDestination(for: OlderChallengeRoute.self) { route in
                OlderChallengeScreen(challengeID: route.challengeID, sync: sync)
            }
            .navigationDestination(for: FriendsMoreRoute.self) { route in
                switch route {
                case .strength: StrengthScreen(sex: sex)
                case .past: PastRacesScreen(sync: sync)
                case .recap(let month): RecapScreen(period: .month(of: month))
                }
            }
            .navigationDestination(for: StrengthBoardRoute.self) { route in
                StrengthBoardScreen(exerciseID: route.exerciseID)
            }
    }
}

/// One lift's whole board, pushed from "See all" on its Strength card.
struct StrengthBoardRoute: Hashable {
    let exerciseID: String
}
