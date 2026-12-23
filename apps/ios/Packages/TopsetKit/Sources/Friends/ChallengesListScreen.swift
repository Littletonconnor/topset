import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// Every challenge, from the Challenges row on Home or "All N challenges" on
/// Friends: invites that need the reader, then running ones (soonest ending
/// first, monthly groups by the end of their month), then those waiting on a
/// friend, each in one row shape, and Past challenges last. + starts one;
/// with nothing yet, the games to swipe through, a card each, and Start for
/// the one on screen.
struct ChallengesListScreen: View {
    let sync: SyncService

    @Environment(\.modelContext) private var context
    @Query private var states: [FriendsState]
    @State private var accepting: String?
    @State private var refusal: String?
    @State private var starting: ChallengeStart?
    @State private var revealing: ChallengeResultRoute?
    /// The gallery card on screen while nothing is running.
    @State private var shown: ChallengeKind? = .week

    private var groups: [(ChallengeRowText.Group, [ChallengeItem])] {
        ChallengeItem.groups(states.first?.challenges ?? .empty, states.first?.clubs ?? .empty)
    }

    var body: some View {
        let today = LocalDate.string(for: .now)
        let atGroupLimit = ClubText.atLimit(states.first?.clubs ?? .empty)
        let unseen = FriendsScreen.unseen(
            states.first?.challenges ?? .empty, seen: states.first?.seenResults ?? [], today: today)
        Group {
            if groups.isEmpty && unseen == nil {
                empty
            } else {
                list(today: today, unseen: unseen, atGroupLimit: atGroupLimit)
            }
        }
        .background(Palette.bg)
        .navigationTitle("Challenges")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Start a challenge", systemImage: "plus") { starting = ChallengeStart() }
            }
        }
        .sheet(item: $starting) { start in
            ChallengeStartSheet(start: start, tab: states.first?.tab ?? .empty, sync: sync)
        }
        .sheet(item: $revealing) { route in ChallengeResultLookup(resultID: route.id, sync: sync) }
        .alert(
            "This challenge can't start",
            isPresented: Binding(get: { refusal != nil }, set: { if !$0 { refusal = nil } })
        ) {
            Button("OK") { refusal = nil }
        } message: {
            Text(verbatim: refusal ?? "")
        }
    }

    private var hasPast: Bool {
        guard let challenges = states.first?.challenges else { return false }
        return !challenges.past.isEmpty || !challenges.trophies.isEmpty
    }

    /// Nothing running, waiting or new: the games to swipe through, one line
    /// on how invites and scoring work, and Start for the game on screen.
    private var empty: some View {
        ScrollView {
            VStack(spacing: Space.s5) {
                ChallengeGallery(current: $shown)
                if hasPast {
                    SeeAllRow(title: String(localized: "Past challenges"), route: FriendsMoreRoute.past)
                        .cardSurface()
                        .padding(.horizontal, Space.s4)
                }
            }
            .padding(.bottom, Space.s6)
        }
        .safeAreaBar(edge: .bottom) {
            let kind = shown ?? .week
            PrimaryButton(ChallengeGuide.startTitle(kind), detail: nil) { starting = start(kind) }
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s2)
        }
    }

    /// The start sheet open on a gallery game. Miles together is a monthly
    /// group; at the group limit the sheet's top says why it can't start one.
    private func start(_ kind: ChallengeKind) -> ChallengeStart {
        guard kind == .milesGoal else { return ChallengeStart(kind: kind) }
        return ClubText.atLimit(states.first?.clubs ?? .empty) ? ChallengeStart() : ChallengeStart(monthly: true)
    }

    private func list(today: String, unseen: ChallengeResultRecord?, atGroupLimit: Bool) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s5) {
                if let result = unseen {
                    ChallengeResultCard(result: result) { revealing = ChallengeResultRoute(id: result.id) }
                }
                ForEach(groups, id: \.0) { entry in
                    let (group, rows) = entry
                    VStack(alignment: .leading, spacing: Space.s3) {
                        SectionLabel(title(group))
                        VStack(spacing: 0) {
                            ForEach(Array(rows.enumerated()), id: \.element.id) { index, item in
                                if index > 0 { Divider().padding(.leading, 68) }
                                ChallengeItemRow(
                                    item: item, today: today, accepting: accepting, onAccept: accept,
                                    onDecline: decline, atGroupLimit: atGroupLimit,
                                    leads: unseen == nil && group == .needsYou && index == 0, sync: sync)
                            }
                        }
                        .cardSurface()
                    }
                }
                if hasPast {
                    SeeAllRow(title: String(localized: "Past challenges"), route: FriendsMoreRoute.past)
                        .cardSurface()
                }
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s6)
        }
    }

    private func title(_ group: ChallengeRowText.Group) -> LocalizedStringKey {
        switch group {
        case .needsYou: "Needs you"
        case .running: "Running"
        case .waiting: "Waiting"
        }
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
