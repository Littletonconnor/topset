import Contracts
import DesignSystem
import Store
import SwiftUI

/// Invites more of the lifter's own friends to a club. Friends already in it
/// or invited aren't listed.
struct ClubInviteSheet: View {
    let club: ClubRecord
    let friends: [FriendRecord]
    let sync: SyncService

    @Environment(\.dismiss) private var dismiss
    @State private var picked: Set<String> = []
    @State private var sending = false
    @State private var refusal: String?

    private var open: [FriendRecord] {
        let inClub = Set(club.members.map(\.athleteID))
        return friends.filter { !inClub.contains($0.athleteID) }
    }

    var body: some View {
        NavigationStack {
            Form {
                if open.isEmpty {
                    Section { Text("Every friend is already in this club.").font(.topsetBody) }
                } else {
                    FriendPicks(friends: open, picked: $picked, title: "Invite")
                }
                if let refusal {
                    Section { Text(verbatim: refusal).font(.topsetFootnote).foregroundStyle(Palette.ink2) }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Palette.bg)
            .navigationTitle("Invite friends")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(sending ? "Sending" : "Send", action: send).disabled(picked.isEmpty || sending)
                }
            }
        }
    }

    private func send() {
        sending = true
        Task {
            let answer = await sync.inviteToClub(club.id, friendIDs: Array(picked))
            sending = false
            refusal = ClubSteps.problem(answer)
            if refusal == nil { dismiss() }
        }
    }
}
