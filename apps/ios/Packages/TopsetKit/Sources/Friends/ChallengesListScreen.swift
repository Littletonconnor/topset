import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// Every challenge, from "All N challenges": invites that need the reader,
/// then running ones (soonest ending first, monthly groups by the end of
/// their month), then those waiting on a friend, each in one row shape.
struct ChallengesListScreen: View {
    let sync: SyncService

    @Environment(\.modelContext) private var context
    @Query private var states: [FriendsState]
    @State private var accepting: String?
    @State private var refusal: String?

    private var groups: [(ChallengeRowText.Group, [ChallengeItem])] {
        ChallengeItem.groups(states.first?.challenges ?? .empty, states.first?.clubs ?? .empty)
    }

    var body: some View {
        let today = LocalDate.string(for: .now)
        let atGroupLimit = ClubText.atLimit(states.first?.clubs ?? .empty)
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s5) {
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
