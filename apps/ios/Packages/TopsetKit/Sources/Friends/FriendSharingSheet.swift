import DesignSystem
import Store
import SwiftUI

/// What friends see as a sheet of its own, from the question about weights on Today and Friends.
struct FriendSharingSheet: View {
    let sync: SyncService

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            FriendSharingScreen(sync: sync)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(role: .close) { dismiss() }
                    }
                }
        }
    }
}
