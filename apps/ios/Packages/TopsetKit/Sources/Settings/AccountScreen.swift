import Contracts
import DesignSystem
import PhotosUI
import Store
import SwiftData
import SwiftUI
import Training

/// You › Account: your photo, how you signed in, signing out and deleting the
/// account. Signing out syncs first and says what would be left behind. Deleting
/// asks first, in the same place, and removes the account on the server too,
/// as the App Store requires. A lifter who started without an account signs
/// in here instead, and Delete my data clears this iPhone.
struct AccountScreen: View {
    let athlete: Athlete
    /// The account's session has ended on this iPhone.
    let needsSignIn: Bool
    /// Nil for a lifter who has no use for one.
    let passkeys: PasskeyBook?
    /// Opens the sign-in sheet, for a lifter without an account.
    let onSignIn: () -> Void
    /// Sends what is waiting and says what is still only on this phone.
    let onCheckSignOut: () async -> SyncService.SignOutCheck
    /// True when a set was logged elsewhere while the sign-out question was open.
    let onCheckAgain: () async -> Bool
    /// Signs out and deletes this phone's copy; sign-in opens.
    let onSignOut: () -> Void
    /// Deletes the account on the server, then everything on this phone. Nil when done.
    let onDelete: () async -> SyncService.DeleteFailure?
    /// Sends a change to who sees the photo.
    let onPhotoChange: () -> Void
    @Environment(\.modelContext) private var context
    @Environment(MembershipService.self) private var membership: MembershipService?
    @Query private var friends: [FriendsState]
    @Query(AccountScreen.anyWorkout) private var workouts: [Workout]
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

    /// Whose training this is, and that it's only here until they sign in. The face is the same as beside your edits in Train.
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
        if needsSignIn {
            Section {
                Button("Sign in again", action: onSignIn)
            } footer: {
                Text("Your training is safe on this iPhone. What’s new goes to your account once you’re in.")
            }
        }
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
        } footer: {
            // Another way in makes another account, so someone back on an empty Topset learns where theirs is.
            if workouts.isEmpty, !needsSignIn { Text(verbatim: Self.otherWayIn(athlete.signIn)) }
        }
        if let passkeys { PasskeySection(book: passkeys) }
        SignOutSection(check: onCheckSignOut, hasMore: onCheckAgain, signOut: onSignOut)
        DeleteSection(
            title: "Delete account",
            footer: "Removes your account, training data and AI connections, here and on Topset.",
            question: "Delete your account?",
            message: membership?.standing.renews == true
                ? "Everything is deleted for good. Apple keeps charging you until you cancel in You › Your plan."
                : "Everything is deleted for good and your AI loses access. Export first to keep a copy.",
            delete: onDelete)
    }

    private static var anyWorkout: FetchDescriptor<Workout> {
        var descriptor = FetchDescriptor<Workout>()
        descriptor.fetchLimit = 1
        return descriptor
    }

    static func otherWayIn(_ signIn: Athlete.SignIn) -> String {
        signIn == .apple
            ? String(
                localized: "No training on this account yet. Used Topset with an email before? Sign out, then use it.")
            : String(
                localized:
                    "No training on this account yet. Used Topset with Apple or another email before? Sign out, then use that."
            )
    }

    /// Training only on this iPhone: Sign in, and Delete my data.
    @ViewBuilder
    private var withoutAccount: some View {
        Section(label: "Account") {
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
                    Motion.animate(.layout) { photo.delete() }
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
                Text("Only you see it.")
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
