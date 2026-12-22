import Contracts
import DesignSystem
import Store
import SwiftUI

/// One kind's details before it is sent: who joins, a duel's lift and length,
/// a miles duel's Even it out, when it starts, its three steps, and what the
/// friends will see. A pair takes one friend; a league, a goal or a miles goal
/// takes more. The friends get an invite.
struct ChallengeSheet: View {
    let kind: ChallengeKind
    let friend: FriendRecord?
    let tab: FriendsTabRecord
    /// Lifts both of you log, from a friend's page; the tab's boards add more.
    let lifts: [String]
    let sync: SyncService
    var rematch: ChallengeSpecRecord?
    /// First screen of the sheet, so it shows Cancel rather than Back.
    var isRoot = false

    @Environment(\.dismiss) private var dismiss
    @State private var pair: String?
    @State private var others: Set<String> = []
    @State private var lift: String?
    @State private var shared: [String] = []
    @State private var weeks = 4
    @State private var even = false
    @State private var starts: ChallengeSpecRecord.Starts = .monday
    @State private var sending = false
    @State private var refusal: String?

    private var friends: [FriendRecord] { tab.people.filter { !$0.me } }

    var body: some View {
        Form {
            if kind.isPair { pairSection } else { friendsSection }
            if kind == .duel { duelSection }
            if kind == .miles { milesSection }
            Section {
                Picker("Starts", selection: $starts) {
                    Text(kind == .goal || kind == .milesGoal ? "On the 1st" : "Monday")
                        .tag(ChallengeSpecRecord.Starts.monday)
                    Text("Now").tag(ChallengeSpecRecord.Starts.now)
                }
            } footer: {
                if let refusal { Text(verbatim: refusal) }
            }
            Section {
                ChallengeHowItWorks(kind: kind, showsHeading: false)
            } header: {
                SectionLabel("How it works")
            } footer: {
                Text("Joining shows everyone in it what this challenge scores, even where What friends see is off.")
            }
        }
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle(ChallengeText.kindName(kind))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { toolbar }
        .onAppear(perform: prefill)
    }

    @ToolbarContentBuilder
    private var toolbar: some ToolbarContent {
        if isRoot {
            ToolbarItem(placement: .cancellationAction) {
                Button(role: .close) { dismiss() }
            }
        }
        ToolbarItem(placement: .confirmationAction) {
            Button(role: .confirm, action: send).accessibilityLabel("Send").disabled(!ready || sending)
        }
    }

    private var pairSection: some View {
        Section {
            Picker("With", selection: $pair) {
                ForEach(friends) { person in Text(verbatim: person.displayName).tag(Optional(person.athleteID)) }
            }
        }
    }

    private var duelSection: some View {
        Section {
            if shared.isEmpty {
                Text("A duel needs a lift you both log. Train one for a few weeks, then start a duel.")
                    .font(.topsetFootnote)
                    .foregroundStyle(Palette.ink2)
            } else {
                Picker("Lift", selection: $lift) {
                    ForEach(shared, id: \.self) { id in Text(verbatim: Catalog.name(id)).tag(Optional(id)) }
                }
                Picker("Length", selection: $weeks) {
                    Text("4 weeks").tag(4)
                    Text("8 weeks").tag(8)
                }
            }
        }
        .onChange(of: pair) {
            shared = sharedLifts(with: pair)
            lift = shared.contains(lift ?? "") ? lift : shared.first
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
            ForEach(friends) { person in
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

    /// A pair has its one friend; a league or a goal 2 to 11, a miles goal or race 1 to 29; a duel a lift.
    private var ready: Bool {
        switch kind {
        case .week, .miles, .both: pair != nil
        case .duel: pair != nil && lift != nil
        case .league, .goal, .milesGoal, .milesRace: kind.friends.contains(others.count)
        }
    }

    private func prefill() {
        pair = friend?.athleteID ?? friends.first?.athleteID
        if let friend { others.insert(friend.athleteID) }
        shared = sharedLifts(with: pair)
        lift = shared.first
        guard let rematch else { return }
        lift = rematch.exerciseID ?? lift
        weeks = rematch.weeks ?? weeks
        even = rematch.even
    }

    private func send() {
        let spec = ChallengeSpecRecord(
            id: "chl_\(ULID.make())", kind: kind, friendIDs: kind.isPair ? [pair].compactMap { $0 } : Array(others),
            exerciseID: kind == .duel ? lift : nil, weeks: kind == .duel ? weeks : nil, starts: starts,
            rematchOf: rematch?.id, even: kind == .miles && even)
        sending = true
        Task {
            let answer = await sync.startChallenge(spec)
            sending = false
            switch answer {
            case .done:
                ChallengeGuide.markSeen(kind)
                dismiss()
            case .refused(let why): refusal = why
            case .needsAccount: refusal = String(localized: "Sign in to challenge friends.")
            case .offline: refusal = String(localized: "Connect to the internet to send a challenge.")
            }
        }
    }
}

extension ChallengeSheet {
    /// Lifts the reader and `pair` both log, by name; worked out when the pair changes, never in `body`.
    fileprivate func sharedLifts(with pair: String?) -> [String] {
        let fromTab = tab.strength.filter { board in
            board.rows.contains(where: \.me) && board.rows.contains { $0.athleteID == pair }
        }
        .map(\.exerciseID)
        // The lifts handed in belong to the friend the sheet opened with.
        let fromStart = pair != nil && pair == friend?.athleteID ? lifts : []
        return Array(Set(fromStart + fromTab)).map { ($0, Catalog.name($0)) }.sorted { $0.1 < $1.1 }.map(\.0)
    }
}
