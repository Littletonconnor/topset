import Contracts
import DesignSystem
import Store
import SwiftUI

/// A new running club: its name and the friends to invite. The lifter joins
/// at once; friends get an invite. Up to 30 people.
struct NewClubSheet: View {
    let friends: [FriendRecord]
    let sync: SyncService

    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var invited: Set<String> = []
    @State private var sending = false
    @State private var refusal: String?

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Name", text: $name, prompt: Text("Dawn milers"))
                        .textInputAutocapitalization(.words)
                } footer: {
                    Text("The first goal comes from what you all ran last month. You can change it any time.")
                }
                FriendPicks(friends: friends, picked: $invited, title: "Invite friends")
                if let refusal {
                    Section { Text(verbatim: refusal).font(.topsetFootnote).foregroundStyle(Palette.ink2) }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Palette.bg)
            .navigationTitle("New club")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(sending ? "Making" : "Make", action: make).disabled(!ready || sending)
                }
            }
        }
    }

    private var ready: Bool {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        return !trimmed.isEmpty && trimmed.count <= 40 && invited.count <= 29
    }

    private func make() {
        let spec = ClubSpecRecord(
            id: "clb_\(ULID.make())", name: name.trimmingCharacters(in: .whitespaces), friendIDs: Array(invited))
        sending = true
        Task {
            let answer = await sync.makeClub(spec)
            sending = false
            refusal = ClubSteps.problem(answer)
            if refusal == nil { dismiss() }
        }
    }
}

/// One row per friend with a tick circle, for inviting to a club, like Invite friends.
struct FriendPicks: View {
    let friends: [FriendRecord]
    @Binding var picked: Set<String>
    let title: LocalizedStringKey

    var body: some View {
        Section(title) {
            ForEach(friends) { person in
                let on = picked.contains(person.athleteID)
                Button {
                    if on { picked.remove(person.athleteID) } else { picked.insert(person.athleteID) }
                } label: {
                    HStack(spacing: Space.s3) {
                        FriendFace(name: person.displayName, size: 32)
                        Text(verbatim: person.displayName).font(.topsetBody).lineLimit(1)
                        Spacer(minLength: Space.s2)
                        Image(systemName: on ? "checkmark.circle.fill" : "circle")
                            .font(.title3)
                            .foregroundStyle(on ? Palette.accent : Palette.ink3)
                    }
                    .foregroundStyle(Palette.ink)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
        .cue(.selection, trigger: picked)
    }
}
