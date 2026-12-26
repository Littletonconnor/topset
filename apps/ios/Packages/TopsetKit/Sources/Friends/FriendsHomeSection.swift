import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// Friends on Today, its last section, in place of a Friends tab. Before the first friend, one
/// invite row that ✕ hides for good (You › Friends stays); from the first
/// friend on, the closest challenge, or everyone's faces while none is on, with See all to the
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
    @AppStorage("friends.homeInvite.closed") private var inviteClosed = false
    @Environment(\.modelContext) private var context
    @State private var adding = false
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
        finished.fetchLimit = FriendsHome.workoutsBeforeInvite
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
                own: own, sharesDays: state.sharing.days)
    }

    public var body: some View {
        let home = self.home
        content(home)
            .modifier(
                FriendsDestinations(
                    sync: sync, onSignIn: onSignIn, onTrackRun: onTrackRun, onStartWorkout: onStartWorkout,
                    onStartDay: onStartDay)
            )
            .sheet(isPresented: $adding) { AddFriendsSheet(sync: sync, onSignIn: onSignIn) }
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
                FriendsCard(home: home)
            }
        } else if FriendsHome.showsInvite(hasFriends: false, closed: inviteClosed, finished: finished.count) {
            TitledSection("Friends") {
                FriendsInviteRow(onInvite: { adding = true }, onClose: { inviteClosed = true })
            }
        }
    }
}

/// Friends, pushed from its section on Today.
struct FriendsScreenRoute: Hashable {}
