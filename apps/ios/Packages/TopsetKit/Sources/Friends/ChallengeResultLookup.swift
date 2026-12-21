import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// A result's page to open, by the result's id.
struct ChallengeResultRoute: Identifiable, Hashable {
    let id: String
}

/// A challenge's result page, found by id in the phone's copy of the
/// challenges: from its notification, the result card on Friends or
/// Challenges, and Past challenges. Closing it marks the result seen. Rematch
/// opens the start sheet over it, and the page closes with that sheet.
public struct ChallengeResultLookup: View {
    private let resultID: String
    private let sync: SyncService

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query private var states: [FriendsState]
    @State private var starting: ChallengeStart?

    public init(resultID: String, sync: SyncService) {
        self.resultID = resultID
        self.sync = sync
    }

    public var body: some View {
        if let result = states.first?.challenges.past.first(where: { $0.id == resultID }) {
            ChallengeRevealScreen(
                result: result, past: states.first?.challenges.past ?? [], onRematch: rematch(result), onDone: close
            )
            .sheet(item: $starting, onDismiss: close, content: startSheet)
        } else {
            NavigationStack {
                ContentUnavailableView(
                    "Result on its way", systemImage: "flag.checkered",
                    description: Text("It shows here once Topset syncs.")
                )
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(role: .close) { dismiss() }
                    }
                }
            }
        }
    }

    /// Rematch, when the result is a pair's against a friend still on the tab.
    private func rematch(_ result: ChallengeResultRecord) -> (() -> Void)? {
        guard let start = FriendsScreen.rematchStart(for: result, tab: states.first?.tab ?? .empty) else { return nil }
        return {
            markSeen()
            starting = start
        }
    }

    private func startSheet(_ start: ChallengeStart) -> some View {
        ChallengeStartSheet(start: start, tab: states.first?.tab ?? .empty, sync: sync)
    }

    private func close() {
        markSeen()
        dismiss()
    }

    private func markSeen() {
        ChallengesBook(context: context).markSeen([resultID])
    }
}
