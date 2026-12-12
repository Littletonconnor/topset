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
                LabeledContent {
                    Text(athlete.signIn == .apple ? "Apple" : "Email")
                } label: {
                    SettingsLabel("Signed in with", symbol: athlete.signIn == .apple ? "apple.logo" : "envelope")
                }
                if let email = athlete.email {
                    LabeledContent {
                        Text(verbatim: email)
                    } label: {
                        SettingsLabel("Email", symbol: "envelope")
                    }
                }
                LabeledContent {
                    Text(athlete.createdAt, format: .dateTime.day().month(.wide).year())
                } label: {
                    SettingsLabel("Member since", symbol: "calendar")
                }
            }
            Section {
                LabeledContent {
                    Text(verbatim: SettingsScreen.text(for: syncStatus))
                        .foregroundStyle(syncStatus == .upToDate ? Palette.ready : Palette.ink2)
                } label: {
                    SettingsLabel("Sync", symbol: "externaldrive.badge.checkmark")
                }
            } footer: {
                Text("Logging works offline. Changes sync the moment you're back online.")
            }
            Section {
                Button("Delete account and all data", role: .destructive) { confirmingDelete = true }
                    .foregroundStyle(Palette.alert)
            } footer: {
                Text("Deletes every workout, program and AI connection on this phone. This can't be undone.")
            }
        }
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle("Account")
        .navigationBarTitleDisplayMode(.inline)
        .confirmationDialog("Delete your account?", isPresented: $confirmingDelete, titleVisibility: .visible) {
            Button("Delete account", role: .destructive) {
                onDelete()
            }
        } message: {
            Text("Every workout, program and AI connection is deleted. This can't be undone.")
        }
    }
}
