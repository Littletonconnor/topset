import Contracts
import DesignSystem
import Store
import SwiftUI

/// Miles together, every month: a name and the friends to invite, pushed
/// from the start sheet's group side. The lifter joins at once; friends get
/// an invite. Up to 30 people, and a goal each month from what they ran.
struct MonthlyGroupForm: View {
    let friends: [FriendRecord]
    let sync: SyncService
    /// Closes the start sheet once the group is made.
    let onDone: () -> Void

    @State private var name = ""
    @State private var invited: Set<String> = []
    @State private var sending = false
    @State private var refusal: String?

    var body: some View {
        Form {
            Section {
                TextField("Name", text: $name, prompt: Text("Dawn milers"))
                    .textInputAutocapitalization(.words)
            } footer: {
                Text(
                    "Starts again on the 1st of each month. The first goal comes from what you all ran last month; you can change it any time."
                )
            }
            FriendPicks(friends: friends, picked: $invited, title: "Invite friends")
            if let refusal {
                Section { Text(verbatim: refusal).font(.topsetFootnote).foregroundStyle(Palette.ink2) }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle(ChallengeText.kindName(.milesGoal))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button(role: .confirm, action: make).accessibilityLabel("Send").disabled(!ready || sending)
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
            if refusal == nil { onDone() }
        }
    }
}

/// One row per friend with a tick circle, for inviting to a monthly group, like Invite friends.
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
                        FriendFace(id: person.athleteID, name: person.displayName, size: 32)
                        Text(verbatim: person.displayName).font(.topsetBody).maxLines(1)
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
