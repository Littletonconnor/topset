import Contracts
import Store
import SwiftUI

/// `AccountScreen` joined to sync: signing out checks what would be left
/// behind, and deleting goes to the server first. From You, and from the page
/// asking to subscribe, where both stay open to a lifter who doesn't.
struct AccountPage: View {
    let athlete: Athlete
    let needsSignIn: Bool
    /// Nil in previews, where there is nothing to send.
    let sync: SyncService?
    /// Signing in, signing out, and the account deleted.
    let onRoute: (SettingsRoute) -> Void
    @State private var passkeys: PasskeyBook

    init(
        athlete: Athlete, needsSignIn: Bool, sync: SyncService?, onRoute: @escaping (SettingsRoute) -> Void
    ) {
        self.athlete = athlete
        self.needsSignIn = needsSignIn
        self.sync = sync
        self.onRoute = onRoute
        _passkeys = State(initialValue: PasskeyBook(account: sync?.configuration?.account))
    }

    var body: some View {
        AccountScreen(
            athlete: athlete, needsSignIn: needsSignIn, passkeys: hasPasskeys ? passkeys : nil,
            onSignIn: { onRoute(.signIn) },
            onCheckSignOut: { await sync?.checkBeforeSignOut() ?? .init(unsent: 0, hasAccount: false) },
            onCheckAgain: { await sync?.hasMoreToSend() ?? false },
            onSignOut: { onRoute(.signOut) },
            onDelete: { await delete() },
            onPhotoChange: { sync?.schedule() }
        )
        .task { if hasPasskeys { await passkeys.load() } }
    }

    /// Sign in with Apple is Face ID already.
    private var hasPasskeys: Bool {
        athlete.hasAccount && athlete.signIn == .email && !needsSignIn && FeatureSwitches.shared.isOn(.passkeys)
    }

    /// Deletes the server's copy first, then asks `AppFeature` to delete this
    /// phone's, so a failure leaves everything where it was. Nil when done.
    private func delete() async -> SyncService.DeleteFailure? {
        if let sync {
            // Signed in with Apple: Apple's sheet gives the code that ends its grant.
            let appleCode = athlete.signIn == .apple ? await AppleReauthorization.code() : nil
            if let failure = await sync.deleteAccount(appleCode: appleCode) { return failure }
        }
        onRoute(.deleteAccount)
        return nil
    }
}
