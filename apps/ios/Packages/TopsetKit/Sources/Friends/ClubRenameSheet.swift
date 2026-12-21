import Contracts
import DesignSystem
import Store
import SwiftUI

/// A club's new name, up to 40 characters, from its maker (or the earliest
/// member once the maker left).
struct ClubRenameSheet: View {
    let club: ClubRecord
    let sync: SyncService

    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var sending = false
    @State private var refusal: String?

    private var trimmed: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Name", text: $name).font(.topsetBody)
                        .onChange(of: name) { _, new in if new.count > 40 { name = String(new.prefix(40)) } }
                } footer: {
                    if let refusal { Text(verbatim: refusal) }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Palette.bg)
            .navigationTitle("Rename group")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(role: .confirm, action: save).accessibilityLabel("Save")
                        .disabled(trimmed.isEmpty || trimmed == club.name || sending)
                }
            }
            .onAppear { name = club.name }
        }
    }

    private func save() {
        sending = true
        Task {
            let answer = await sync.renameClub(club.id, name: trimmed)
            sending = false
            refusal = ClubSteps.problem(answer)
            if refusal == nil { dismiss() }
        }
    }
}
