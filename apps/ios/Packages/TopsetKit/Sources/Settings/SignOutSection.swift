import DesignSystem
import Store
import SwiftUI

/// You › Account › Sign out. Tapping sends whatever is still waiting first,
/// then iOS's action sheet says what signing out leaves behind: nothing when
/// all of it reached the account, otherwise how many changes and the progress
/// photos that live only on this iPhone.
struct SignOutSection: View {
    /// Sends what is waiting and says what is still only on this phone.
    let check: () async -> SyncService.SignOutCheck
    /// Signs out and deletes this phone's copy; sign-in opens.
    let signOut: () -> Void

    @State private var checking = false
    @State private var result: SyncService.SignOutCheck?
    /// Progress photos on this iPhone, counted at the tap rather than on every render.
    @State private var photos = 0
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
                Text(verbatim: Self.message(for: result, photos: photos))
            }
        } footer: {
            Text("Your training stays in your Topset account.")
        }
    }

    private func askFirst() async {
        checking = true
        result = await check()
        photos = ProgressPhotos().all().count
        checking = false
        confirming = true
    }

    /// "Sign out" when nothing is lost; "Sign out anyway" when something is.
    static func button(for check: SyncService.SignOutCheck?) -> String {
        guard let check, check.hasAccount, check.unsent == 0 else { return String(localized: "Sign out anyway") }
        return String(localized: "Sign out")
    }

    /// What signing out leaves behind, in one or two sentences.
    static func message(for check: SyncService.SignOutCheck?, photos: Int) -> String {
        let training: String
        switch check {
        case .some(let check) where !check.hasAccount:
            training = String(localized: "Your training is only on this iPhone. Export it first to keep a copy.")
        case .some(let check) where check.unsent == 1:
            training = String(
                localized: "1 change hasn't reached your account yet. Sync once you're online to keep it.")
        case .some(let check) where check.unsent > 1:
            training = String(
                localized:
                    "\(check.unsent) changes haven't reached your account yet. Sync once you're online to keep them.")
        default:
            training = String(localized: "Everything has reached your account. This iPhone's copy is removed.")
        }
        guard photos > 0 else { return training }
        return training + " " + String(localized: "Progress photos are kept on this iPhone only and are removed.")
    }
}
