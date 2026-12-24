import DesignSystem
import PhotosUI
import Store
import SwiftData
import SwiftUI
import Training

/// You › Account: your photo, how you signed in, sync, signing out and deleting the
/// account. Signing out syncs first and says what would be left behind. Deleting
/// asks first, in the same place, and removes the account on the server too,
/// as the App Store requires. A lifter who started without an account signs
/// in here instead, and Delete my data clears this iPhone.
struct AccountScreen: View {
    let athlete: Athlete
    let syncStatus: SyncService.Status
    /// Opens the sign-in sheet, for a lifter without an account.
    let onSignIn: () -> Void
    /// Sends what is waiting and says what is still only on this phone.
    let onCheckSignOut: () async -> SyncService.SignOutCheck
    /// Signs out and deletes this phone's copy; sign-in opens.
    let onSignOut: () -> Void
    /// Deletes the account on the server, then everything on this phone. Nil when done.
    let onDelete: () async -> SyncService.DeleteFailure?
    /// Sends a change to who sees the photo.
    let onPhotoChange: () -> Void
    @Environment(\.modelContext) private var context
    @Query private var friends: [FriendsState]
    /// Every avatar of yours reads it.
    private let photo = ProfilePhoto.shared
    @State private var picked: PhotosPickerItem?

    var body: some View {
        Form {
            scene
            photoSection
            if athlete.hasAccount {
                accountSections
            } else {
                withoutAccount
            }
        }
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle("Account")
        .navigationBarTitleDisplayMode(.inline)
    }

    /// Whose training this is, and that it's only here until they sign in; the Sync row says the rest. The face is the same as beside your edits in Programs.
    private var scene: some View {
        SceneSection(
            SceneCard(
                athlete.goal.liftID,
                title: athlete.displayName.isEmpty ? Text("Your account") : Text(verbatim: athlete.displayName),
                detail: athlete.hasAccount ? nil : Text("Only on this iPhone")
            ) { ReviewAvatar(.you, size: 64) })
    }

    @ViewBuilder
    private var accountSections: some View {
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
            Text("Logging works offline. Changes sync when you're back online.")
        }
        SignOutSection(check: onCheckSignOut, signOut: onSignOut)
        DeleteSection(
            title: "Delete account",
            footer: "Removes your account, training data and AI connections, here and on Topset.",
            question: "Delete your account?",
            message: "Everything is deleted for good and your AI loses access. Export first to keep a copy.",
            delete: onDelete)
    }

    /// Training only on this iPhone: Sign in, and Delete my data.
    @ViewBuilder
    private var withoutAccount: some View {
        Section(label: "Account") {
            LabeledContent {
                Text("Only on this iPhone")
            } label: {
                SettingsLabel("Your training", symbol: "iphone")
            }
            Button("Sign in", action: onSignIn)
        } footer: {
            Text("Sign in to back up your training and connect your AI. Everything on this iPhone comes with you.")
        }
        DeleteSection(
            title: "Delete my data",
            footer: "Removes your training from this iPhone.",
            question: "Delete your data?",
            message: "Everything on this iPhone is deleted for good. Export first to keep a copy.",
            delete: onDelete)
    }
}

/// Your photo: picked from the library, shown in a circle, removable.
extension AccountScreen {
    private var photoSection: some View {
        // Read here, on the main actor: the picker's label closure is Sendable.
        let hasPhoto = photo.jpeg != nil
        return Section {
            PhotosPicker(selection: $picked, matching: .images) {
                if !hasPhoto {
                    Label("Choose photo", systemImage: "photo")
                } else {
                    Label("Change photo", systemImage: "photo")
                }
            }
            if hasPhoto {
                Toggle("Show to friends", systemImage: "person.2", isOn: showsPhoto)
                Button("Remove photo", systemImage: "trash", role: .destructive) {
                    Motion.animate(.layout) { photo.remove() }
                    FriendsBook(context: context).photoChanged(hadPhoto: true, hasPhoto: false)
                    onPhotoChange()
                }
            }
        } footer: {
            if !hasPhoto, showsPhoto.wrappedValue {
                Text("Friends you add see it beside your name. You can turn that off once it’s here.")
            } else if showsPhoto.wrappedValue {
                Text("Friends you added see it beside your name. Your AI never does.")
            } else {
                Text("Only you see it, on this iPhone.")
            }
        }
        .onChange(of: picked) { _, item in
            guard let item else { return }
            Task { await use(item) }
        }
    }

    private func use(_ item: PhotosPickerItem) async {
        defer { picked = nil }
        guard let data = try? await item.loadTransferable(type: Data.self) else { return }
        let hadPhoto = photo.jpeg != nil
        guard await photo.set(data) else { return }
        FriendsBook(context: context).photoChanged(hadPhoto: hadPhoto, hasPhoto: true)
        onPhotoChange()
    }

    private var showsPhoto: Binding<Bool> {
        Binding(
            get: { FriendsBook.showsPhoto(friends.first, hasPhoto: photo.jpeg != nil) },
            set: { on in
                FriendsBook(context: context).setShowsPhoto(on, hasPhoto: photo.jpeg != nil)
                onPhotoChange()
            })
    }
}
