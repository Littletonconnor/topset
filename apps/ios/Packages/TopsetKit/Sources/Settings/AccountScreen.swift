import DesignSystem
import Store
import SwiftUI

/// You › Account: how you signed in, sync, and deleting the account. Deleting
/// asks first, in the same place.
struct AccountScreen: View {
    let athlete: Athlete
    let syncStatus: SyncService.Status
    let onDelete: () -> Void

    @State private var confirmingDelete = false

    var body: some View {
        Form {
            Section(label: "Sign-in") {
                LabeledContent("Signed in with", value: athlete.signIn == .apple ? "Apple" : String(localized: "Email"))
                if let email = athlete.email {
                    LabeledContent("Email", value: email)
                }
                LabeledContent("Member since", value: athlete.createdAt.formatted(.dateTime.month(.abbreviated).year()))
            }
            Section {
                LabeledContent("Sync", value: SettingsScreen.text(for: syncStatus))
            } footer: {
                Text("Logging works offline. Changes sync the moment you're back online.")
            }
            Section {
                Button("Delete account", role: .destructive) { confirmingDelete = true }
            } footer: {
                Text("Deletes every workout, program and AI connection on this phone. This can't be undone.")
            }
        }
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle("Account")
        .navigationBarTitleDisplayMode(.inline)
        .confirmationDialog("Delete your account?", isPresented: $confirmingDelete, titleVisibility: .visible) {
            Button("Delete account and all data", role: .destructive) {
                onDelete()
            }
        } message: {
            Text("Every workout, program and AI connection is deleted. This can't be undone.")
        }
    }
}
