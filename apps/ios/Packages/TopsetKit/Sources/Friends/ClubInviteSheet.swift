import Contracts
import DesignSystem
import Store
import SwiftUI

/// Invites more of the lifter's own friends to a club. Every friend is listed with where they stand:
/// In and Waiting can't be picked, Not now can be asked one more time, then stays Not now. The
/// footer counts places against the club's 30, the picked included.
struct ClubInviteSheet: View {
    let club: ClubRecord
    let friends: [FriendRecord]
    let sync: SyncService

    @Environment(\.dismiss) private var dismiss
    @State private var picked: Set<String> = []
    @State private var sending = false
    @State private var refusal: String?

    private var byID: [String: ClubMemberRecord] {
        Dictionary(club.members.map { ($0.athleteID, $0) }, uniquingKeysWith: { first, _ in first })
    }

    private var full: Bool {
        club.members.filter { $0.state != .declined }.count + picked.count >= ClubText.peopleMax
    }

    var body: some View {
        NavigationStack {
            Form {
                if friends.isEmpty {
                    Section { Text("Add friends in You › Friends to invite them.").font(.topsetBody) }
                } else {
                    Section {
                        ForEach(friends) { row($0) }
                    } footer: {
                        Text(verbatim: refusal ?? ClubText.seats(club, adding: picked.count))
                            .monospacedDigit()
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Palette.bg)
            .navigationTitle("Invite friends")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(role: .confirm, action: send).accessibilityLabel("Send").disabled(picked.isEmpty || sending)
                }
            }
            .cue(.selection, trigger: picked)
        }
    }

    @ViewBuilder
    private func row(_ person: FriendRecord) -> some View {
        let member = byID[person.athleteID]
        if let state = ClubText.inviteState(member) {
            HStack(spacing: Space.s3) {
                FriendFace(id: person.athleteID, name: person.displayName, size: 32)
                SideBySide {
                    Text(verbatim: person.displayName).font(.topsetBody).maxLines(1)
                } trailing: {
                    Text(verbatim: state).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
            }
            .opacity(member?.state == .declined ? 0.6 : 1)
            .accessibilityElement(children: .combine)
        } else {
            let on = picked.contains(person.athleteID)
            Button {
                if on { picked.remove(person.athleteID) } else { picked.insert(person.athleteID) }
            } label: {
                HStack(spacing: Space.s3) {
                    FriendFace(id: person.athleteID, name: person.displayName, size: 32)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: person.displayName).font(.topsetBody).maxLines(1)
                        if let again = ClubText.askAgain(member) {
                            Text(verbatim: again).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                        }
                    }
                    Spacer(minLength: Space.s2)
                    Image(systemName: on ? "checkmark.circle.fill" : "circle")
                        .font(.title3)
                        .foregroundStyle(on ? Palette.accent : Palette.ink3)
                }
                .foregroundStyle(Palette.ink)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .disabled(!on && full)
            .accessibilityAddTraits(on ? .isSelected : [])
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
