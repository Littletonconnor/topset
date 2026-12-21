import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// Every challenge, from the Challenges row on Home or "All N challenges" on
/// Friends: invites that need the reader, then running ones (soonest ending
/// first, monthly groups by the end of their month), then those waiting on a
/// friend, each in one row shape, and Past challenges last. + starts one;
/// with nothing yet, the system empty state says why anyone can win and
/// offers one Start a challenge (the start sheet names each kind).
struct ChallengesListScreen: View {
    let sync: SyncService

    @Environment(\.modelContext) private var context
    @Query private var states: [FriendsState]
    @State private var accepting: String?
    @State private var refusal: String?
    @State private var starting: ChallengeStart?
    @State private var revealing: ChallengeResultRoute?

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

    /// Nothing running, waiting or new: one symbol, one line, one button.
    private var empty: some View {
        ContentUnavailableView {
            Label("Challenge a friend", systemImage: "trophy")
        } description: {
            Text("Everyone plays against their own plan, so a beginner can beat an elite lifter.")
        } actions: {
            Button("Start a challenge") { starting = ChallengeStart() }
                .buttonStyle(.borderedProminent)
            if hasPast {
                NavigationLink("Past challenges", value: FriendsMoreRoute.past)
            }
        }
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
                                    onDecline: decline, atGroupLimit: atGroupLimit, sync: sync)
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
