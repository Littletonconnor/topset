import Store
import SwiftUI

/// Under You › Friends: what friends see, and who was blocked once someone is.
struct FriendPrivacyRows: View {
    let sync: SyncService
    let hasBlocked: Bool

    var body: some View {
        Section {
            NavigationLink {
                FriendSharingScreen(sync: sync)
            } label: {
                Label("What friends see", systemImage: "eye")
            }
            if hasBlocked {
                NavigationLink {
                    BlockedScreen(sync: sync)
                } label: {
                    Label("Blocked", systemImage: "hand.raised")
                }
            }
        }
    }
}
