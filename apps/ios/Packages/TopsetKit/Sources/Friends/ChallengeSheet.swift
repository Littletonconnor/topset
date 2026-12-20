import Contracts
import DesignSystem
import Store
import SwiftUI

/// Challenge a friend: a week, a lift duel, a weekly league or a goal
/// together. A league or a goal can take more friends. A duel picks one lift
/// you both log, for 4 or 8 weeks. Each starts now, with each plan cut to the
/// days left, or on Monday (the 1st for a goal). The friend gets an invite.
struct ChallengeSheet: View {
    let friend: FriendRecord
    /// Every friend, for a league or a goal.
    let friends: [FriendRecord]
    /// Lifts both of you log, for a duel.
    let lifts: [String]
    let sync: SyncService
    var rematch: ChallengeSpecRecord?

    @Environment(\.dismiss) private var dismiss
    @State private var kind: ChallengeKind = .week
    @State private var others: Set<String> = []
    @State private var lift: String?
    @State private var weeks = 4
    @State private var starts: ChallengeSpecRecord.Starts = .now
    @State private var sending = false
    @State private var refusal: String?

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Challenge", selection: $kind) {
                        ForEach(ChallengeKind.allCases, id: \.self) { kind in
                            Text(verbatim: ChallengeText.kindName(kind)).tag(kind)
                        }
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                } footer: {
                    Text(verbatim: ChallengeText.kindDetail(kind))
                }
                if kind == .duel { duelSection }
                if !kind.isPair { friendsSection }
                Section {
                    Picker("Starts", selection: $starts) {
                        Text("Now").tag(ChallengeSpecRecord.Starts.now)
                        Text(kind == .goal ? "On the 1st" : "Monday").tag(ChallengeSpecRecord.Starts.monday)
                    }
                } footer: {
                    if let refusal { Text(verbatim: refusal) }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Palette.bg)
            .navigationTitle("Challenge \(FriendsText.firstName(friend.displayName))")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { toolbar }
            .onAppear(perform: prefill)
        }
    }

    @ToolbarContentBuilder
    private var toolbar: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            Button("Cancel") { dismiss() }
        }
        ToolbarItem(placement: .confirmationAction) {
            Button(sending ? "Sending" : "Send", action: send).disabled(!ready || sending)
        }
    }

    private var duelSection: some View {
        Section {
            if lifts.isEmpty {
                Text("A duel needs a lift you both log. Train one together for a few weeks first.")
                    .font(.topsetFootnote)
                    .foregroundStyle(Palette.ink2)
            } else {
                Picker("Lift", selection: $lift) {
                    ForEach(lifts, id: \.self) { id in Text(verbatim: Catalog.name(id)).tag(Optional(id)) }
                }
                Picker("Length", selection: $weeks) {
                    Text("4 weeks").tag(4)
                    Text("8 weeks").tag(8)
                }
            }
        }
    }

    private var friendsSection: some View {
        Section("With") {
            ForEach(friends.filter { !$0.me }) { person in
                Toggle(isOn: member(person.athleteID)) {
                    Text(verbatim: person.displayName).font(.topsetBody)
                }
            }
        }
    }

    private func member(_ id: String) -> Binding<Bool> {
        Binding(
            get: { others.contains(id) },
            set: { on in
                if on { others.insert(id) } else { others.remove(id) }
            })
    }

    /// A pair has its one friend; a league or a goal 2 to 11; a duel a lift.
    private var ready: Bool {
        switch kind {
        case .week: true
        case .duel: lift != nil
        case .league, .goal: (2...11).contains(others.count)
        }
    }

    private func prefill() {
        others.insert(friend.athleteID)
        lift = lifts.first
        guard let rematch else { return }
        kind = rematch.kind
        lift = rematch.exerciseID ?? lift
        weeks = rematch.weeks ?? weeks
        starts = .monday
    }

    private func send() {
        let spec = ChallengeSpecRecord(
            id: "chl_\(ULID.make())", kind: kind, friendIDs: kind.isPair ? [friend.athleteID] : Array(others),
            exerciseID: kind == .duel ? lift : nil, weeks: kind == .duel ? weeks : nil, starts: starts,
            rematchOf: rematch?.id)
        sending = true
        Task {
            let answer = await sync.startChallenge(spec)
            sending = false
            switch answer {
            case .done: dismiss()
            case .refused(let why): refusal = why
            case .needsAccount: refusal = String(localized: "Sign in to challenge friends.")
            case .offline: refusal = String(localized: "Connect to the internet to send a challenge.")
            }
        }
    }
}
