import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// A month the lifter won in a challenge that starts itself, over everything: the cup it gave. Closing it
/// marks it seen, so it shows once.
struct AutomaticWonScreen: View {
    let win: AutomaticChallengesRecord.Win
    let sync: SyncService

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query private var states: [FriendsState]
    @State private var leaders: Leaders?

    /// The newest one not yet seen, until the next month has ended too; nil when there is none.
    static func unseen(_ state: FriendsState, hidden: Set<String> = [], today: String) -> AutomaticChallengesRecord.Win?
    {
        let seen = state.seenResults.union(hidden)
        return state.automatic.wins.first {
            !seen.contains($0.id) && ChallengeText.days(from: $0.month, to: today) <= freshDays
        }
    }

    /// From the 1st of the month won to the end of the next, when that one's winner is known instead.
    private static let freshDays = 31 + 31

    var body: some View {
        NavigationStack {
            TrophyWonPage(won: TrophyWon(win), leaders: leaders, light: TrailLight(at: .now)) {
                PrimaryButton("Done", action: close)
                if leaders != nil { SeeLeaderboard() }
            }
            .modifier(LeaderDestinations(sync: sync))
        }
        .pageWidth()
        .onChange(of: states.first?.version, initial: true) { leaders = Leaders(states.first) }
        .cueOnAppear(.challengeWon)
    }

    private func close() {
        ChallengesBook(context: context).markSeen([win.id])
        dismiss()
    }
}
