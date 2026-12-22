import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// Friends on Home, in place of a Friends tab. Before the first friend, one
/// invite card that ✕ hides for good (You › Friends stays); from the first
/// friend on, a section that can't be hidden: two quiet rows, Challenges and
/// Friends, each opening its own screen. Home stays about the lifter's own
/// training, so the section never grows past them.
public struct FriendsHomeSection: View {
    private let sync: SyncService
    private let onSignIn: () -> Void

    @Query private var states: [FriendsState]
    @Query private var athletes: [Athlete]
    @Query private var finished: [Workout]
    @AppStorage("friends.homeInvite.closed") private var inviteClosed = false
    @State private var adding = false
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
            : FriendsHome(
                key: key, tab: state.tab, challenges: state.challenges, groups: state.clubs, today: today,
                seen: state.seenResults)
    }

    public var body: some View {
        let home = self.home
        content(home)
            .modifier(
                FriendsDestinations(sync: sync, onSignIn: onSignIn, sex: athletes.first?.sex, people: home.tab.people)
            )
            .sheet(isPresented: $adding) { AddFriendsSheet(sync: sync, onSignIn: onSignIn) }
            .onChange(of: home, initial: true) { _, now in kept = now }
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
            Text("Friends").font(.topsetTitle3).foregroundStyle(Palette.ink).accessibilityAddTraits(.isHeader)
            VStack(spacing: 0) {
                challengesRow(home)
                Divider().padding(.leading, 68)
                friendsRow(home)
            }
            .cardSurface()
        }
    }

    private func challengesRow(_ home: FriendsHome) -> some View {
        NavigationLink(value: ChallengesListRoute()) {
            HomeFriendsRow(title: "Challenges", detail: home.challenges) {
                Image(systemName: "trophy")
                    .font(.topsetBody)
                    .inFixedShape()
                    .foregroundStyle(Palette.accent)
                    .frame(width: 40, height: 40)
                    .background(Palette.fillControl, in: .rect(cornerRadius: Radius.sm))
            } trailing: {
                if home.needsYou > 0 { Badge(verbatim: String(localized: "\(home.needsYou) new")) }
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
}

/// One row of the Friends section: something on the left, a title, a line
/// under it, and a chevron.
private struct HomeFriendsRow<Leading: View, Trailing: View>: View {
    let title: LocalizedStringKey
    let detail: String?
    let leading: Leading
    let trailing: Trailing

    init(
        title: LocalizedStringKey, detail: String?, @ViewBuilder leading: () -> Leading,
        @ViewBuilder trailing: () -> Trailing
    ) {
        self.title = title
        self.detail = detail
        self.leading = leading()
        self.trailing = trailing()
    }

    var body: some View {
        HStack(spacing: Space.s3) {
            leading.accessibilityHidden(true)
            SideBySide {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.topsetBody).foregroundStyle(Palette.ink)
                    if let detail {
                        Text(verbatim: detail).font(.topsetFootnote).foregroundStyle(Palette.ink2).maxLines(1)
                    }
                }
            } trailing: {
                trailing
            }
            Chevron()
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s2)
        .frame(minHeight: 60)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}

extension HomeFriendsRow where Trailing == EmptyView {
    init(title: LocalizedStringKey, detail: String?, @ViewBuilder leading: () -> Leading) {
        self.init(title: title, detail: detail, leading: leading) { EmptyView() }
    }
}

/// Friends, pushed from the Friends row on Home.
struct FriendsScreenRoute: Hashable {}
