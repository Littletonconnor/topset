import DesignSystem
import Store
import SwiftData
import SwiftUI

/// Ask your AI about the running program, a day or an exercise, as a sheet
/// of its own over the Program and Day screens.
struct AskAISheet: View {
    let topic: AskTopic
    /// Closes the sheet; the caller opens Connect your AI once it is gone.
    let onConnect: () -> Void

    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Athlete.createdAt) private var athletes: [Athlete]

    var body: some View {
        NavigationStack {
            AskAIScreen(athlete: athletes.first, topic: topic, onConnect: onConnect)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Close", systemImage: "xmark") { dismiss() }
                    }
                }
        }
    }
}
