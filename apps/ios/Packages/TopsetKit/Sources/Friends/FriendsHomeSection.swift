import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// Friends on Home, in place of a Friends tab. Before the first friend, one
/// invite card that ✕ hides for good (You › Friends stays); from the first
/// friend on, a section that can't be hidden: the challenges that need you or
/// are running, with their score, then one row into Friends. Home stays about
/// the lifter's own training, so the section is at most three rows.
public struct FriendsHomeSection: View {
    private let sync: SyncService
    private let onSignIn: () -> Void

    @Environment(\.modelContext) private var context
    @Query private var states: [FriendsState]
    @Query private var athletes: [Athlete]
    @Query private var finished: [Workout]
    @AppStorage("friends.homeInvite.closed") private var inviteClosed = false
    @State private var adding = false
    @State private var starting: ChallengeStart?
    @State private var accepting: String?
    @State private var refusal: String?
    @State private var kept = FriendsHome.empty
    /// Today's date, read once and again when the day changes, never per row.
    @State private var today = LocalDate.string(for: .now)

    /// - Parameters:
    ///   - sync: sends invites and answers, and reads Friends when it opens.
    ///   - onSignIn: opens sign-in, for adding friends without an account.
    public init(sync: SyncService, onSignIn: @escaping () -> Void) {
        self.sync = sync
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
        return kept.key == key && kept.today == today
            ? kept
            : FriendsHome(key: key, tab: state.tab, challenges: state.challenges, groups: state.clubs, today: today)
    }

    public var body: some View {
        let home = self.home
        content(home)
            .modifier(
                FriendsDestinations(sync: sync, onSignIn: onSignIn, sex: athletes.first?.sex, people: home.tab.people)
            )
            .sheet(isPresented: $adding) { AddFriendsSheet(sync: sync, onSignIn: onSignIn) }
            .sheet(item: $starting) { start in
                ChallengeStartSheet(start: start, tab: home.tab, sync: sync)
            }
            .onChange(of: home, initial: true) { _, now in kept = now }
            .task {
                for await _ in NotificationCenter.default.notifications(named: .NSCalendarDayChanged) {
                    today = LocalDate.string(for: .now)
                }
            }
            .alert(
                "This challenge can't start",
                isPresented: Binding(get: { refusal != nil }, set: { if !$0 { refusal = nil } })
            ) {
                Button("OK") { refusal = nil }
            } message: {
                Text(verbatim: refusal ?? "")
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
        let rows = home.rows
        return VStack(alignment: .leading, spacing: Space.s3) {
            HStack(alignment: .firstTextBaseline) {
                Text("Friends").font(.topsetTitle3).foregroundStyle(Palette.ink).accessibilityAddTraits(.isHeader)
                Spacer(minLength: Space.s2)
                // A + rather than a second "Start" on Today, beside Start for the day's workout.
                Button("Start a challenge", systemImage: "plus") { starting = ChallengeStart() }
                    .labelStyle(.iconOnly)
                    .font(.topsetBody.weight(.semibold))
                    .foregroundStyle(.tint)
                    .buttonStyle(.plain)
                    .frame(minWidth: HitTarget.min, minHeight: HitTarget.min, alignment: .trailing)
                    .padding(.vertical, -Space.s3)
            }
            VStack(spacing: 0) {
                ForEach(rows) { item in
                    ChallengeItemRow(
                        item: item, today: home.today, accepting: accepting, onAccept: accept,
                        onDecline: decline, atGroupLimit: home.atGroupLimit, sync: sync)
                    Divider().padding(.leading, 68)
                }
                if rows.isEmpty {
                    startRow
                    Divider().padding(.leading, 68)
                }
                friendsRow(home)
            }
            .cardSurface()
        }
    }

    private var startRow: some View {
        Button {
            starting = ChallengeStart()
        } label: {
            HomeFriendsRow(
                title: "Start a challenge", detail: String(localized: "A duel with one friend, or a group")
            ) {
                Image(systemName: "plus")
                    .font(.topsetBody)
                    .foregroundStyle(Palette.accent)
                    .frame(width: 40, height: 40)
                    .background(Palette.fillControl, in: .rect(cornerRadius: Radius.sm))
            }
        }
        .buttonStyle(.plain)
    }

    private func friendsRow(_ home: FriendsHome) -> some View {
        NavigationLink(value: FriendsScreenRoute()) {
            HomeFriendsRow(title: "Friends", detail: home.news) {
                FaceStack(names: home.faces.map { (name: $0, me: false) })
                    .frame(width: 40, alignment: .leading)
            }
        }
        .buttonStyle(.plain)
    }

    private func accept(_ challenge: ChallengeRecord) {
        accepting = challenge.id
        Task {
            let answer = await sync.acceptChallenge(challenge.id)
            accepting = nil
            refusal = FriendsScreen.refusal(answer)
            if refusal == nil { ChallengeGuide.markSeen(challenge.kind) }
        }
    }

    private func decline(_ challenge: ChallengeRecord) {
        ChallengesBook(context: context).decline(challenge.id)
        sync.schedule()
    }
}

/// One row of the Friends section: something on the left, a title, a line
/// under it, and a chevron.
private struct HomeFriendsRow<Leading: View>: View {
    let title: LocalizedStringKey
    let detail: String?
    @ViewBuilder let leading: Leading

    var body: some View {
        HStack(spacing: Space.s3) {
            leading.accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.topsetBody).foregroundStyle(Palette.ink)
                if let detail {
                    Text(verbatim: detail).font(.topsetFootnote).foregroundStyle(Palette.ink2).lineLimit(1)
                }
            }
            Spacer(minLength: Space.s2)
            Chevron()
        }
        .padding(.horizontal, Space.s4)
        .frame(minHeight: 60)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}

/// Friends, pushed from the Friends row on Home.
struct FriendsScreenRoute: Hashable {}
