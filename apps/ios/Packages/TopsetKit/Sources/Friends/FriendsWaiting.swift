import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// What friends are waiting on the lifter for, handed to Today's Waiting on
/// you list as rows: a challenge that just ended, a record taken from a friend, a challenge to answer, a friend
/// asking whether they ran together, and once, whether to show friends their
/// weights. Home draws the list; what each row opens is here.
public struct FriendsWaiting: View {
    private let sync: SyncService
    private let list: ([WaitingItem]) -> AnyView

    @Query private var states: [FriendsState]
    @State private var answering: Race?
    @State private var asked: RanWithAskRecord?
    @State private var revealing: RaceResultRoute?
    /// A record just taken from a friend, and the one whose page is open.
    @State private var taken: RecordTaken?
    @State private var showing: RecordTaken?
    /// What friends see, opened from the question about weights.
    @State private var showsSharing = false
    @State private var own = OwnWeek()
    @Environment(\.modelContext) private var context

    /// - Parameters:
    ///   - sync: sends the lifter's answers.
    ///   - list: draws these rows among everything else that is waiting.
    public init(sync: SyncService, list: @escaping ([WaitingItem]) -> AnyView) {
        self.sync = sync
        self.list = list
    }

    public var body: some View {
        waiting.onChange(of: states.first?.version, initial: true) {
            taken = states.first.flatMap { RecordTaken.unseen($0) }
        }
    }

    @ViewBuilder
    private var waiting: some View {
        let items = states.first.map { rows(for: $0) } ?? []
        // Opening a result takes its row away, so the page it opened keeps the stack here until it closes.
        if !items.isEmpty || isOpen {
            VStack(spacing: 0) { list(items) }
                .onAppear { own = OwnWeek.read(in: context, for: states.first?.challenges ?? .empty) }
                .sheet(item: $answering) { race in RaceInviteSheet(race: race, sync: sync) }
                .sheet(item: $asked) { ask in RanWithAskSheet(ask: ask, sync: sync) }
                .sheet(isPresented: $showsSharing) { FriendSharingSheet(sync: sync) }
                .fullScreenCover(item: $showing) { RecordTakenScreen(taken: $0) }
                .fullScreenCover(item: $revealing) { route in RaceResultScreen(resultID: route.id, sync: sync) }
        } else {
            list([])
        }
    }

    private var isOpen: Bool {
        answering != nil || asked != nil || revealing != nil || showing != nil || showsSharing
    }

    /// Only reads the week when something waits, so Today costs nothing extra without it.
    private func rows(for state: FriendsState) -> [WaitingItem] {
        let challenges = state.challenges
        let asks = state.runsTogether.asks
        let result = FriendsHome.unseen(
            challenges, seen: state.seenResults, today: LocalDate.string(for: .now))
        guard !challenges.invites.isEmpty || !asks.isEmpty || result != nil || taken != nil || state.asksForWeights
        else { return [] }
        let week = FriendsWeek(
            tab: state.tab, own: own, monday: FriendsWeek.monday(), sharesDays: state.sharing.days)
        let races = challenges.invites.compactMap { Race($0, week: week) }.filter { $0.stage == .asked }
        var rows: [WaitingItem] = []
        if let result { rows.append(item(result, colors: week.colors)) }
        if let taken { rows.append(.record(taken) { showing = taken }) }
        for race in races { rows.append(.challenge(race) { answering = race }) }
        for ask in asks { rows.append(item(ask, color: week.colors[ask.fromID])) }
        if state.asksForWeights {
            rows.append(.weights(state.tab, more: { showsSharing = true }) { answerWeights($0) })
        }
        return rows
    }

    private func answerWeights(_ share: Bool) {
        FriendsBook(context: context).answerWeights(share)
        sync.schedule()
    }

    private func item(_ result: ChallengeResultRecord, colors: [String: PlateColor]) -> WaitingItem {
        let friend = result.members.first { !$0.me }
        return WaitingItem(
            id: result.id, title: ChallengeArrival.title(result), detail: String(localized: "See how it went"),
            button: String(localized: "See"),
            mark: friend.map {
                FriendFace(
                    id: $0.athleteID, name: $0.displayName, size: WaitingRow.mark, color: colors[$0.athleteID] ?? .red)
            }
        ) { revealing = RaceResultRoute(id: result.id) }
    }

    private func item(_ ask: RanWithAskRecord, color: PlateColor?) -> WaitingItem {
        WaitingItem(
            id: ask.id, title: RanWithText.ask(ask), detail: RanWithText.run(ask),
            button: String(localized: "Answer"),
            mark: FriendFace(id: ask.fromID, name: ask.fromName, size: WaitingRow.mark, color: color)
        ) { asked = ask }
    }
}

extension WaitingItem {
    /// "You took a record from Riley".
    static func record(_ taken: RecordTaken, open: @escaping () -> Void) -> WaitingItem {
        WaitingItem(
            id: "record-\(taken.id)", title: RecordText.took(taken.board), detail: RecordText.name(taken.board),
            button: String(localized: "See"),
            mark: LeaderFace(person: taken.board.holder.person, size: WaitingRow.mark),
            open: open)
    }

    /// "Show Justin your weights?", asked once of a lifter whose friends don't see weights.
    /// A tap on the row opens What friends see, so only the button itself shares.
    static func weights(
        _ tab: FriendsTabRecord, more: @escaping () -> Void, answer: @escaping (Bool) -> Void
    ) -> WaitingItem {
        WaitingItem(
            id: "friends-weights", title: weightsQuestion(tab),
            detail: String(localized: "Every set’s weight and reps, past workouts too"),
            button: String(localized: "Show"),
            mark: Image(systemName: "dumbbell").font(.topsetSymbolCard).foregroundStyle(Palette.ink2)
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge),
            decline: .init(String(localized: "No")) { answer(false) }, more: more
        ) { answer(true) }
    }

    /// Names the friend while there is only one; the answer covers everyone.
    static func weightsQuestion(_ tab: FriendsTabRecord) -> String {
        let friends = tab.people.filter { !$0.me }
        guard friends.count == 1, let friend = friends.first else {
            return String(localized: "Show friends your weights?")
        }
        return String(localized: "Show \(FriendsText.firstName(friend.displayName)) your weights?")
    }

    /// "Maya challenged you", on Today and at the top of Friends: who, what it is on and until when.
    static func challenge(_ race: Race, open: @escaping () -> Void) -> WaitingItem {
        WaitingItem(
            id: race.id, title: RaceText.headline(race),
            detail: RaceText.terms(race, today: LocalDate.string(for: .now)), button: String(localized: "Answer"),
            mark: RaceFace(side: race.friend, size: WaitingRow.mark), open: open)
    }
}

/// The invite itself: what it is, how it goes, and I'm in or Not now.
/// Either answer closes it.
struct RaceInviteSheet: View {
    let race: Race
    let sync: SyncService

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
    @Query private var states: [FriendsState]

    /// Still waiting for an answer.
    private var isAsked: Bool { states.first?.challenges.invites.contains { $0.id == race.id } ?? false }

    var body: some View {
        NavigationStack {
            ScrollView {
                RaceInviteCard(race: race, sync: sync) {
                    ChallengesBook(context: context).decline(race.id)
                    sync.schedule()
                }
                .padding(.horizontal, Space.s4)
            }
            .background(Palette.bg)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { dismiss() }
                }
            }
        }
        .presentationDetents(typeSize.isAccessibilitySize || !race.more.isEmpty ? [.large] : [.fraction(0.75), .large])
        .onChange(of: isAsked) { _, asked in
            if !asked { dismiss() }
        }
    }
}
