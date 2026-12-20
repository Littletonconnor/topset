import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// Every challenge, from "All N challenges": invites that need the reader,
/// then running ones (soonest ending first), then those waiting on a friend,
/// each in the same row shape as the tab.
struct ChallengesListScreen: View {
    let sync: SyncService

    @Environment(\.modelContext) private var context
    @Query private var states: [FriendsState]
    @State private var accepting: String?
    @State private var refusal: String?

    private var groups: [(ChallengeRowText.Group, [ChallengeRecord])] {
        let all = ChallengeRowText.ordered(states.first?.challenges ?? .empty)
        return [ChallengeRowText.Group.needsYou, .running, .waiting].compactMap { group in
            let rows = all.filter { ChallengeRowText.group($0) == group }
            return rows.isEmpty ? nil : (group, rows)
        }
    }

    var body: some View {
        let today = LocalDate.string(for: .now)
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s5) {
                ForEach(groups, id: \.0) { entry in
                    let (group, rows) = entry
                    VStack(alignment: .leading, spacing: Space.s3) {
                        SectionLabel(title(group))
                        VStack(spacing: 0) {
                            ForEach(Array(rows.enumerated()), id: \.element.id) { index, challenge in
                                if index > 0 { Divider().padding(.leading, 68) }
                                row(challenge, group: group, today: today)
                            }
                        }
                        .cardSurface()
                    }
                }
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s6)
        }
        .background(Palette.bg)
        .navigationTitle("Challenges")
        .alert(
            "This challenge can't start",
            isPresented: Binding(get: { refusal != nil }, set: { if !$0 { refusal = nil } })
        ) {
            Button("OK") { refusal = nil }
        } message: {
            Text(verbatim: refusal ?? "")
        }
    }

    private func title(_ group: ChallengeRowText.Group) -> LocalizedStringKey {
        switch group {
        case .needsYou: "Needs you"
        case .running: "Running"
        case .waiting: "Waiting"
        }
    }

    @ViewBuilder
    private func row(_ challenge: ChallengeRecord, group: ChallengeRowText.Group, today: String) -> some View {
        if group == .needsYou {
            ChallengeInviteRow(challenge: challenge, accepting: accepting, onAccept: accept, onDecline: decline)
        } else {
            NavigationLink(value: ChallengeRoute(challengeID: challenge.id)) {
                HStack {
                    ChallengeRow(challenge: challenge, today: today)
                    Chevron().padding(.trailing, Space.s4)
                }
            }
            .buttonStyle(.plain)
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
