import DesignSystem
import Store
import SwiftUI

/// A destructive row at the foot of a settings screen: iOS's action sheet
/// asks first, the row reads "Deleting…" while the server deletes its copy,
/// and a failure shows in the footer with what to do next. Nothing on the
/// phone changes until the server has answered.
struct DeleteSection: View {
    let title: LocalizedStringKey
    let footer: LocalizedStringKey
    let question: LocalizedStringKey
    let message: LocalizedStringKey
    /// Deletes on the server, then on this phone. Nil when it went through.
    let delete: () async -> SyncService.DeleteFailure?

    @State private var confirming = false
    @State private var deleting = false
    @State private var failure: SyncService.DeleteFailure?

    var body: some View {
        Section {
            Button(role: .destructive) {
                confirming = true
            } label: {
                if deleting {
                    Text("Deleting…")
                } else {
                    Text(title)
                }
            }
            .foregroundStyle(Palette.alert)
            .disabled(deleting)
            .confirmationDialog(question, isPresented: $confirming, titleVisibility: .visible) {
                Button(title, role: .destructive) {
                    Task { await run() }
                }
            } message: {
                Text(message)
            }
        } footer: {
            if let failure {
                Text(Self.advice(for: failure))
            } else {
                Text(footer)
            }
        }
    }

    private func run() async {
        deleting = true
        failure = nil
        failure = await delete()
        deleting = false
    }

    /// One plain line on what to do next.
    static func advice(for failure: SyncService.DeleteFailure) -> LocalizedStringKey {
        switch failure {
        case .offline: "Deleting needs a connection. Try again once you're online."
        case .needsSignIn: "Sign in again, then delete."
        case .failed: "That didn't go through. Try again in a moment."
        }
    }
}
