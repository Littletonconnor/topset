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
    /// Challenge rows on Home before the Friends row.
    static let shown = 2
    /// Finished workouts before the invite card first shows: never on day one.
    static let workoutsBeforeInvite = 2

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

    /// - Parameters:
    ///   - sync: sends invites and answers, and reads Friends when it opens.
    ///   - onSignIn: opens sign-in, for adding friends without an account.
    public init(sync: SyncService, onSignIn: @escaping () -> Void) {
        self.sync = sync
        self.onSignIn = onSignIn
        var finished = WorkoutQuery.completed()
        finished.fetchLimit = Self.workoutsBeforeInvite
        _finished = Query(finished)
    }

    private var state: FriendsState? { states.first }

    public var body: some View {
        content
            .modifier(FriendsDestinations(sync: sync, onSignIn: onSignIn, sex: athletes.first?.sex, people: people))
            .sheet(isPresented: $adding) { AddFriendsSheet(sync: sync, onSignIn: onSignIn) }
            .sheet(item: $starting) { start in
                ChallengeStartSheet(start: start, tab: state?.tab ?? .empty, sync: sync)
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

    private var people: [FriendRecord] { state?.tab.people ?? [] }

    @ViewBuilder
    private var content: some View {
        if state?.hasFriends == true {
            section
        } else if !inviteClosed && finished.count >= Self.workoutsBeforeInvite {
            FriendsInviteCard(onInvite: { adding = true }, onClose: { inviteClosed = true })
        }
    }

    private var section: some View {
        let rows = Array(ChallengeRowText.ordered(state?.challenges ?? .empty).prefix(Self.shown))
        return VStack(alignment: .leading, spacing: Space.s3) {
            HStack(alignment: .firstTextBaseline) {
                Text("Friends").font(.topsetTitle3).foregroundStyle(Palette.ink).accessibilityAddTraits(.isHeader)
                Spacer(minLength: Space.s2)
                Button("Start") { starting = ChallengeStart() }
                    .font(.topsetCallout.weight(.semibold))
                    .foregroundStyle(.tint)
                    .buttonStyle(.plain)
                    .frame(minHeight: HitTarget.min)
                    .padding(.vertical, -Space.s3)
                    .accessibilityLabel("Start a challenge")
            }
            VStack(spacing: 0) {
                ForEach(rows, id: \.id) { challenge in
                    challengeRow(challenge)
                    Divider().padding(.leading, 68)
                }
                if rows.isEmpty {
                    startRow
                    Divider().padding(.leading, 68)
                }
                friendsRow
            }
            .cardSurface()
        }
    }

    @ViewBuilder
    private func challengeRow(_ challenge: ChallengeRecord) -> some View {
        if ChallengeRowText.group(challenge) == .needsYou {
            ChallengeInviteRow(challenge: challenge, accepting: accepting, onAccept: accept, onDecline: decline)
        } else {
            NavigationLink(value: ChallengeRoute(challengeID: challenge.id)) {
                HStack {
                    ChallengeRow(challenge: challenge, today: LocalDate.string(for: .now))
                    Chevron().padding(.trailing, Space.s4)
                }
            }
            .buttonStyle(.plain)
        }
    }

    private var startRow: some View {
        Button {
            starting = ChallengeStart()
        } label: {
            HomeFriendsRow(
                title: "Start a challenge", detail: String(localized: "A week, a lift duel, a league or a goal")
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

    private var friendsRow: some View {
        NavigationLink(value: FriendsScreenRoute()) {
            HomeFriendsRow(title: "Friends", detail: FriendsText.homeNews(state?.tab ?? .empty)) {
                FaceStack(names: people.filter { !$0.me }.map { (name: $0.displayName, me: false) })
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
