import DesignSystem
import Store
import SwiftUI

/// A friend's page, pushed from a row on the tab.
struct FriendPageRoute: Hashable {
    let friendID: String
}

/// A friend's lift in History, pushed from their page.
public struct FriendLiftRoute: Hashable {
    public let exerciseID: String
    public let friendID: String
}

/// Every screen Friends pushes from Home: Friends itself, a friend's page, a
/// challenge and the links at its foot.
struct FriendsDestinations: ViewModifier {
    let sync: SyncService
    let onSignIn: () -> Void
    let onTrackRun: () -> Void
    let onStartWorkout: () -> Void
    let lift: (FriendLiftRoute) -> AnyView

    func body(content: Content) -> some View {
        content
            .navigationDestination(for: FriendsScreenRoute.self) { _ in FriendsScreen(sync: sync, onSignIn: onSignIn) }
            .navigationDestination(for: TrailRoute.self) { _ in TrailScreen(sync: sync, onStart: onTrackRun) }
            .navigationDestination(for: FriendPageRoute.self) { route in
                FriendPageScreen(friendID: route.friendID, sync: sync)
            }
            .navigationDestination(for: FriendLiftRoute.self) { lift($0) }
            .navigationDestination(for: RaceRoute.self) { route in
                RaceScreen(
                    raceID: route.raceID, sync: sync, onTrackRun: onTrackRun, onStartWorkout: onStartWorkout)
            }
            .navigationDestination(for: OlderChallengeRoute.self) { route in
                OlderChallengeScreen(challengeID: route.challengeID, sync: sync)
            }
            .navigationDestination(for: FriendsMoreRoute.self) { route in
                switch route {
                case .strength: StrengthScreen(sync: sync, onSignIn: onSignIn)
                case .past: PastRacesScreen(sync: sync)
                case .recap(let month): RecapScreen(period: .month(of: month))
                }
            }
    }
}
