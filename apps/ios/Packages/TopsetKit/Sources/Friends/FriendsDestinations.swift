import Contracts
import DesignSystem
import Store
import SwiftUI

/// A friend's page, pushed from a row on the tab.
struct FriendPageRoute: Hashable {
    let friendID: String
}

/// A friend's lift, pushed from their page or a challenge.
public struct FriendLiftRoute: Hashable {
    public let exerciseID: String
    public let friendID: String
}

/// How Friends opens a friend's lift, a page another feature draws. The app sets it once,
/// over its tabs and every sheet a friend's page can open in.
public struct FriendLiftLink {
    let page: (FriendLiftRoute) -> AnyView

    public init(page: @escaping (FriendLiftRoute) -> AnyView) { self.page = page }
}

extension EnvironmentValues {
    @Entry public var friendLiftLink: FriendLiftLink?
}

/// Every lift a friend does, pushed from their page.
struct FriendLiftsRoute: Hashable {
    let friendID: String
}

/// One of a friend's workouts, pushed from their page.
struct FriendWorkoutRoute: Hashable {
    let workout: FriendWorkoutRecord
}

/// Every workout a friend did in three months, pushed from their page.
struct FriendWorkoutsRoute: Hashable {
    let friendID: String
}

/// A friend's friends, pushed from the count on their page.
struct TheirFriendsRoute: Hashable {
    let friendID: String
}

/// The challenges the lifter and a friend finished, just the two of them, pushed from that friend's page.
struct ChallengesTogetherRoute: Hashable {
    let friendID: String
    /// "Maya".
    let name: String
}

/// A friend's page and what it pushes about their training and the two of you, for every stack that opens one.
struct FriendPageDestinations: ViewModifier {
    let sync: SyncService

    @Environment(\.friendLiftLink) private var lift

    func body(content: Content) -> some View {
        content
            .navigationDestination(for: FriendPageRoute.self) {
                FriendPageScreen(friendID: $0.friendID, sync: sync).timed(as: .friend)
            }
            .navigationDestination(for: FriendWorkoutRoute.self) {
                FriendWorkoutScreen(workout: $0.workout).timed(as: .friendWorkout)
            }
            .navigationDestination(for: FriendWorkoutsRoute.self) {
                FriendWorkoutsScreen(friendID: $0.friendID).timed(as: .friendWorkouts)
            }
            .navigationDestination(for: FriendLiftsRoute.self) {
                FriendLiftsScreen(friendID: $0.friendID).timed(as: .friendLifts)
            }
            .navigationDestination(for: TheirFriendsRoute.self) {
                TheirFriendsScreen(friendID: $0.friendID, sync: sync).timed(as: .theirFriends)
            }
            .navigationDestination(for: ChallengesTogetherRoute.self) {
                PastRacesScreen(sync: sync, with: $0).timed(as: .pastChallenges)
            }
            .navigationDestination(for: FriendLiftRoute.self) { lift?.page($0).timed(as: .friendLift) }
    }
}

/// Every screen Friends pushes from Home: Friends itself, a friend's page, a
/// challenge and past challenges.
struct FriendsDestinations: ViewModifier {
    let sync: SyncService
    let onSignIn: () -> Void
    let onTrackRun: () -> Void
    let onStartWorkout: () -> Void
    let onStartDay: (ProgramDay) -> Void

    func body(content: Content) -> some View {
        content
            .navigationDestination(for: FriendsScreenRoute.self) { _ in
                FriendsScreen(sync: sync, onSignIn: onSignIn).timed(as: .friends)
            }
            .navigationDestination(for: AllFriendsRoute.self) { _ in AllFriendsScreen().timed(as: .allFriends) }
            .navigationDestination(for: TrailRoute.self) { _ in
                TrailScreen(sync: sync, onStart: onTrackRun).timed(as: .trail)
            }
            .navigationDestination(for: TogetherRoute.self) { _ in
                TogetherScreen(sync: sync, onStart: onStartDay).timed(as: .together)
            }
            .modifier(FriendPageDestinations(sync: sync))
            .modifier(LeaderDestinations(sync: sync, starts: .init(workout: onStartWorkout, run: onTrackRun)))
            .navigationDestination(for: RaceRoute.self) { route in
                RaceScreen(
                    raceID: route.raceID, sync: sync, onTrackRun: onTrackRun, onStartWorkout: onStartWorkout
                )
                .timed(as: .challenge)
            }
            .navigationDestination(for: AutomaticListRoute.self) { _ in
                AutomaticListScreen(sync: sync).timed(as: .automaticChallenges)
            }
            .navigationDestination(for: AutomaticRoute.self) { route in
                AutomaticScreen(
                    kind: route.kind, sync: sync, start: RaceStarts(workout: onStartWorkout, cardio: onTrackRun)
                )
                .timed(as: .automaticChallenge)
            }
            .navigationDestination(for: PastRacesRoute.self) { _ in
                PastRacesScreen(sync: sync).timed(as: .pastChallenges)
            }
    }
}
