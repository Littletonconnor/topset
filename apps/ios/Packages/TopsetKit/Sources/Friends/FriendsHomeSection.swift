import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// Friends on Today, in place of a Friends tab. Before the first friend, one
/// invite card that ✕ hides for good (You › Friends stays); from the first
/// friend on, one card that can't be hidden: the bar everyone loads this week,
/// the trail everyone is on, and whoever trained last with Cheer beside them.
/// A friend asking to race comes first, and so does a result, until answered or opened.
public struct FriendsHomeSection: View {
    private let sync: SyncService
    private let onSignIn: () -> Void
    private let onTrackRun: () -> Void

    @Query private var states: [FriendsState]
    @Query private var athletes: [Athlete]
    @Query private var finished: [Workout]
    @AppStorage("friends.homeInvite.closed") private var inviteClosed = false
    @Environment(\.modelContext) private var context
    @State private var adding = false
    @State private var opened: FriendWorkoutRecord?
    /// The race result whose page is open.
    @State private var revealing: RaceResultRoute?
    /// The lifter's own training this week, read when a workout is saved.
    @State private var own = OwnWeek()
    @State private var kept = FriendsHome.empty
    /// Today's date, read once and again when the day changes, never per row.
    @State private var today = LocalDate.string(for: .now)

    /// - Parameters:
    ///   - sync: sends invites and answers, and reads Friends when it opens.
    ///   - onSignIn: opens sign-in, for adding friends without an account.
    ///   - onTrackRun: opens Run or walk, from the trail.
    public init(sync: SyncService, onSignIn: @escaping () -> Void, onTrackRun: @escaping () -> Void) {
        self.sync = sync
        self.onTrackRun = onTrackRun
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
                seen: state.seenResults, own: own, sharesDays: state.sharing.days)
    }

    public var body: some View {
        let home = self.home
        content(home)
            .modifier(
                FriendsDestinations(
                    sync: sync, onSignIn: onSignIn, onTrackRun: onTrackRun, sex: athletes.first?.sex,
                    people: home.tab.people)
            )
            .sheet(isPresented: $adding) { AddFriendsSheet(sync: sync, onSignIn: onSignIn) }
            .sheet(item: $opened) { workout in FriendWorkoutSheet(workout: workout, week: home.week, sync: sync) }
            .fullScreenCover(item: $revealing) { route in RaceResultScreen(resultID: route.id, sync: sync) }
            .onChange(of: home, initial: true) { _, now in kept = now }
            .onChange(of: finished.first?.updatedAt, initial: true) { own = OwnWeek.read(in: context) }
            .onChange(of: today) { own = OwnWeek.read(in: context) }
            .task {
                for await _ in NotificationCenter.default.notifications(named: .NSCalendarDayChanged) {
                    today = LocalDate.string(for: .now)
                }
            }
    }

    @ViewBuilder
    private func content(_ home: FriendsHome) -> some View {
        if state?.hasFriends == true {
            section(home)
        } else if FriendsHome.showsInvite(hasFriends: false, closed: inviteClosed, finished: finished.count) {
            FriendsInviteCard(onInvite: { adding = true }, onClose: { inviteClosed = true })
        }
    }

    private func section(_ home: FriendsHome) -> some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            ForEach(home.invites) { race in
                RaceInviteCard(race: race, sync: sync) {
                    ChallengesBook(context: context).decline(race.id)
                    sync.schedule()
                }
            }
            if let result = home.result {
                RaceResultRow(result: result) { revealing = RaceResultRoute(id: result.id) }
            }
            FriendsCard(home: home, onOpen: { opened = $0 }, onCheer: { cheer($0, tab: home.tab) })
        }
    }

    private func cheer(_ workout: FriendWorkoutRecord, tab: FriendsTabRecord) {
        guard let me = tab.people.first(where: \.me) else { return }
        FriendsBook(context: context).toggleCheer(
            workout, me: CheererRecord(athleteID: me.athleteID, displayName: me.displayName))
        sync.schedule()
    }
}

/// Friends, pushed from its card on Today.
struct FriendsScreenRoute: Hashable {}
