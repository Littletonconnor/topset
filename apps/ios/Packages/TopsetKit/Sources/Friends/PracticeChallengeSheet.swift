import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// Start a challenge as the guide shows it: the same sheet, over the practice
/// friends, with the guide's card.
public struct PracticeChallengeSheet: View {
    private let sync: SyncService
    @Query private var states: [FriendsState]

    /// - Parameter sync: the practice stage's, which sends nothing.
    public init(sync: SyncService) {
        self.sync = sync
    }

    public var body: some View {
        ChallengeStartSheet(start: ChallengeStart(), tab: states.first?.tab ?? .empty, sync: sync)
            .guideCardInSheet()
    }
}
