import Contracts
import DesignSystem
import Store
import SwiftUI

/// You › Account › Passkey, for someone who signs in by email: Face ID in place of the emailed code. Takes no room
/// until the account has said whether it has one.
struct PasskeySection: View {
    let book: PasskeyBook

    @State private var confirming = false

    var body: some View {
        // A group, so the reading starts while there is still nothing to show.
        Group {
            switch book.state {
            case .unknown: EmptyView()
            case .none:
                Section {
                    Button("Add a passkey", systemImage: "person.badge.key") { Task { await book.add() } }
                        .disabled(book.isBusy)
                } footer: {
                    footer("Sign in with Face ID next time, with no code to wait for.")
                }
            case .added(let passkey):
                Section {
                    LabeledContent {
                        if let name = passkey.name { Text(verbatim: name) }
                    } label: {
                        SettingsLabel("Passkey", symbol: "person.badge.key")
                    }
                    Button("Remove passkey", systemImage: "trash", role: .destructive) { confirming = true }
                        .disabled(book.isBusy)
                        .confirmationDialog("Remove your passkey?", isPresented: $confirming, titleVisibility: .visible)
                    {
                        Button("Remove passkey", role: .destructive) { Task { await book.remove() } }
                    } message: {
                        Text("You’ll sign in with an emailed code instead.")
                    }
                } footer: {
                    footer("Face ID signs you in on any iPhone that has it.")
                }
            }
        }
    }

    /// What it does, or why the last tap didn't go through.
    private func footer(_ words: LocalizedStringKey) -> Text {
        switch book.problem {
        case .none: Text(words)
        case .offline: Text("No connection. Try again once you’re online.")
        case .some: Text("That didn’t go through. Try again.")
        }
    }
}
