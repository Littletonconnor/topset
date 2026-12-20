import Contracts
import DesignSystem
import Store
import SwiftUI

/// Challenge a friend: a week, a lift duel, a weekly league, a goal together,
/// a miles duel or a miles goal. A league, a goal or a miles goal can take
/// more friends. A duel picks one lift you both log, for 4 or 8 weeks; a miles
/// duel can be evened out against each runner's usual week. Each starts now,
/// or on Monday (the 1st for a goal). The friend gets an invite.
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
    @State private var even = false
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
                if kind == .miles { milesSection }
                if !kind.isPair { friendsSection }
                Section {
                    Picker("Starts", selection: $starts) {
                        Text("Now").tag(ChallengeSpecRecord.Starts.now)
                        Text(kind == .goal || kind == .milesGoal ? "On the 1st" : "Monday")
                            .tag(ChallengeSpecRecord.Starts.monday)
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

    private var milesSection: some View {
        Section {
            Toggle("Even it out", isOn: $even)
        } footer: {
            Text("Each of you is judged by the share of your own usual week, from the 4 weeks before.")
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

    /// A pair has its one friend; a league or a goal 2 to 11, a miles goal 1 to 29; a duel a lift.
    private var ready: Bool {
        switch kind {
        case .week, .miles: true
        case .duel: lift != nil
        case .league, .goal, .milesGoal: kind.friends.contains(others.count)
        }
    }

    private func prefill() {
        others.insert(friend.athleteID)
        lift = lifts.first
        guard let rematch else { return }
        kind = rematch.kind
        lift = rematch.exerciseID ?? lift
        weeks = rematch.weeks ?? weeks
        even = rematch.even
        starts = .monday
    }

    private func send() {
        let spec = ChallengeSpecRecord(
            id: "chl_\(ULID.make())", kind: kind, friendIDs: kind.isPair ? [friend.athleteID] : Array(others),
            exerciseID: kind == .duel ? lift : nil, weeks: kind == .duel ? weeks : nil, starts: starts,
            rematchOf: rematch?.id, even: kind == .miles && even)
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
