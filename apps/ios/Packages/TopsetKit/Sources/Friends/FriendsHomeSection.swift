import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// Friends on Today, last on the page, in place of a Friends tab. Before the first friend
/// it isn't there: Get set up, higher on Today, has the invite. From the first
/// friend on, the leaderboard and every challenge the lifter is in, or everyone's faces while none is on, with See all to the
/// Friends screen. What a friend is waiting for sits higher on
/// Today, in `FriendsWaiting`.
public struct FriendsHomeSection: View {
    private let sync: SyncService
    private let onSignIn: () -> Void
    private let onTrackRun: () -> Void
    private let onStartWorkout: () -> Void
    private let onStartDay: (ProgramDay) -> Void

    @Query private var states: [FriendsState]
    @Query private var finished: [Workout]
    @Environment(\.modelContext) private var context
    /// The lifter's own training this week, read when a workout is saved.
    @State private var own = OwnWeek()
    @State private var kept = FriendsHome.empty
    /// Today's date, read once and again when the day changes, never per row.
    @State private var today = LocalDate.string(for: .now)

    /// - Parameters:
    ///   - sync: sends invites and answers, and reads Friends when it opens.
    ///   - onSignIn: opens sign-in, for adding friends without an account.
    ///   - onTrackRun: opens Cardio, from the trail.
    ///   - onStartWorkout: starts today's workout, from a challenge.
    ///   - onStartDay: starts the program's next workout, from the week with friends.
    public init(
        sync: SyncService, onSignIn: @escaping () -> Void, onTrackRun: @escaping () -> Void,
        onStartWorkout: @escaping () -> Void, onStartDay: @escaping (ProgramDay) -> Void
    ) {
        self.sync = sync
        self.onTrackRun = onTrackRun
        self.onStartWorkout = onStartWorkout
        self.onStartDay = onStartDay
        self.onSignIn = onSignIn
        var finished = WorkoutQuery.completed()
        finished.fetchLimit = 1
        _finished = Query(finished)
    }

    private var state: FriendsState? { states.first }

    /// The section's rows, kept until the stored friends data or the day change.
    private var home: FriendsHome {
        guard let state else { return .empty }
        let key = state.version
        return kept.key == key && kept.today == today && kept.own == own
            ? kept
            : FriendsHome(
                key: key, tab: state.tab, challenges: state.challenges, today: today,
                automatic: state.automatic, own: own, sharesDays: state.sharing.days, leaders: Leaders(state))
    }

    public var body: some View {
        let home = self.home
        content(home)
            .modifier(
                FriendsDestinations(
                    sync: sync, onSignIn: onSignIn, onTrackRun: onTrackRun, onStartWorkout: onStartWorkout,
                    onStartDay: onStartDay)
            )
            .onChange(of: home, initial: true) { _, now in kept = now }
            .onChange(of: finished.first?.updatedAt, initial: true) { readOwn() }
            .onChange(of: today) { readOwn() }
            .onChange(of: state?.version) { readOwn() }
            .task {
                for await _ in NotificationCenter.default.notifications(named: .NSCalendarDayChanged) {
                    today = LocalDate.string(for: .now)
                }
            }
    }

    private func readOwn() { own = OwnWeek.read(in: context, for: state?.challenges ?? .empty) }

    @ViewBuilder
    private func content(_ home: FriendsHome) -> some View {
        if state?.hasFriends == true {
            TitledSection("Friends") {
                NavigationLink("See all", value: FriendsScreenRoute())
                    .accessibilityLabel("Friends, See all")
                    .accessibilityInputLabels(["See all", "Friends"])
            } content: {
                FriendsCard(home: home, sync: sync)
            }
        }
    }
}

/// Friends, pushed from its section on Today.
struct FriendsScreenRoute: Hashable {}
