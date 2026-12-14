import DesignSystem
import Store
import SwiftUI

/// You › Account: how you signed in, sync, signing out and deleting the
/// account. Signing out syncs first and says what would be left behind. Deleting
/// asks first, in the same place, and removes the account on the server too,
/// as the App Store requires.
struct AccountScreen: View {
    let athlete: Athlete
    let syncStatus: SyncService.Status
    /// Sends what is waiting and says what is still only on this phone.
    let onCheckSignOut: () async -> SyncService.SignOutCheck
    /// Signs out and deletes this phone's copy; sign-in opens.
    let onSignOut: () -> Void
    /// Deletes the account on the server, then everything on this phone. Nil when done.
    let onDelete: () async -> SyncService.DeleteFailure?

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
                NavigationLink(value: SettingsPage.sync) {
                    SettingsLabel(
                        "Sync", verbatimDetail: SettingsScreen.text(for: syncStatus),
                        symbol: "externaldrive.badge.checkmark")
                }
            } footer: {
                Text("Logging works offline. Changes sync the moment you're back online.")
            }
            SignOutSection(check: onCheckSignOut, signOut: onSignOut)
            DeleteSection(
                title: "Delete account",
                footer: "Removes your account, training data and AI connections, here and on Topset.",
                question: "Delete your account?",
                message: "Everything is deleted for good and your AI loses access. Export first to keep a copy.",
                delete: onDelete)
        }
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle("Account")
        .navigationBarTitleDisplayMode(.inline)
    }
}
