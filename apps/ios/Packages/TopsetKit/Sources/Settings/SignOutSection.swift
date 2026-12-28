import DesignSystem
import Store
import SwiftUI

/// You › Account › Sign out. Tapping sends whatever is still waiting first,
/// then iOS's action sheet says what signing out leaves behind: nothing when
/// all of it reached the account, otherwise how many changes, photos included.
struct SignOutSection: View {
    /// Sends what is waiting and says what is still only on this phone.
    let check: () async -> SyncService.SignOutCheck
    /// Signs out and deletes this phone's copy; sign-in opens.
    let signOut: () -> Void

    @State private var checking = false
    @State private var result: SyncService.SignOutCheck?
    @State private var confirming = false

    var body: some View {
        Section {
            Button(role: .destructive) {
                Task { await askFirst() }
            } label: {
                if checking {
                    Text("Syncing…")
                } else {
                    Text("Sign out")
                }
            }
            .foregroundStyle(Palette.alert)
            .disabled(checking)
            .confirmationDialog("Sign out of Topset?", isPresented: $confirming, titleVisibility: .visible) {
                Button(Self.button(for: result), role: .destructive) {
                    Diagnostics.note("sign out confirmed", area: "settings", ["unsent": .int(result?.unsent ?? 0)])
                    signOut()
                }
            } message: {
                Text(verbatim: Self.message(for: result))
            }
        } footer: {
            Text("Your training stays in your Topset account.")
        }
    }

    private func askFirst() async {
        checking = true
        result = await check()
        checking = false
        confirming = true
    }

    /// "Sign out" when nothing is lost; "Sign out anyway" when something is.
    static func button(for check: SyncService.SignOutCheck?) -> String {
        guard let check, check.hasAccount, !check.needsSignIn, check.unsent == 0 else {
            return String(localized: "Sign out anyway")
        }
        return String(localized: "Sign out")
    }

    /// What signing out leaves behind, in one or two sentences.
    static func message(for check: SyncService.SignOutCheck?) -> String {
        switch check {
        case .some(let check) where !check.hasAccount:
            String(localized: "Your training is only on this iPhone. Export it first to keep a copy.")
        case .some(let check) where check.needsSignIn && check.unsent == 0:
            String(localized: "Sign in again first, so anything new reaches your account.")
        case .some(let check) where check.needsSignIn:
            check.unsent == 1
                ? String(localized: "1 change hasn't reached your account. Sign in again first to keep it.")
                : String(
                    localized: "\(check.unsent) changes haven't reached your account. Sign in again first to keep them."
                )
        case .some(let check) where check.unsent == 1:
            String(
                localized: "1 change hasn't reached your account yet. Sync once you're online to keep it.")
        case .some(let check) where check.unsent > 1:
            String(
                localized:
                    "\(check.unsent) changes haven't reached your account yet. Sync once you're online to keep them.")
        default:
            String(localized: "Everything has reached your account. This iPhone's copy is removed.")
        }
    }
}
