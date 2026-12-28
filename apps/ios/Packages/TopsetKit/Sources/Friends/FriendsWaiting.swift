import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// What friends are waiting on the lifter for, handed to the Waiting on
/// you list on Today and at the top of Friends as rows: a challenge that just ended, a record taken from a friend, a challenge to answer, a friend
/// asking whether they ran together, and once, that friends will see their
/// weights. The caller draws the list; what each row opens is here.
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
    /// The month won whose page is open.
    @State private var won: AutomaticChallengesRecord.Win?
    /// What friends see, opened from the row about weights.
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
            if FriendsBook(context: context).shareWeightsOnceTold() { sync.schedule() }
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
                .fullScreenCover(item: $won) { AutomaticWonScreen(win: $0, sync: sync) }
                .fullScreenCover(item: $revealing) { route in RaceResultScreen(resultID: route.id, sync: sync) }
        } else {
            list([])
        }
    }

    private var isOpen: Bool {
        answering != nil || asked != nil || revealing != nil || showing != nil || showsSharing || won != nil
    }

    /// Only reads the week when something waits, so Today costs nothing extra without it.
    private func rows(for state: FriendsState) -> [WaitingItem] {
        let challenges = state.challenges
        let asks = state.runsTogether.asks
        let today = LocalDate.string(for: .now)
        let result = FriendsHome.unseen(challenges, seen: state.seenResults, today: today)
        let month = AutomaticWonScreen.unseen(state, today: today)
        let colors = FriendsWeek.colors(state.tab.people)
        let automatic = WaitingItem.automatic(
            state, colors: colors, book: AutomaticBook(context: context), sync: sync)
        guard
            !challenges.invites.isEmpty || !asks.isEmpty || result != nil || taken != nil || state.tellsAboutWeights
                || month != nil || automatic != nil
        else { return [] }
        let week = FriendsWeek(
            tab: state.tab, own: own, monday: FriendsWeek.monday(), sharesDays: state.sharing.days)
        let races = challenges.invites.compactMap { Race($0, week: week) }.filter { $0.stage == .asked }
        var rows: [WaitingItem] = []
        if let result { rows.append(item(result, colors: week.colors)) }
        if let month { rows.append(.won(month) { won = month }) }
        if let taken { rows.append(.record(taken) { showing = taken }) }
        for race in races { rows.append(.challenge(race) { answering = race }) }
        if let automatic { rows.append(automatic) }
        for ask in asks { rows.append(item(ask, color: week.colors[ask.fromID])) }
        if state.tellsAboutWeights {
            rows.append(.weights(FriendsBook(context: context), sync: sync) { showsSharing = true })
        }
        return rows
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

    /// Tells a lifter whose weights are still off that friends will see them. A tap on the words opens
    /// What friends see; OK shares them now, and otherwise they show a day after this was on screen.
    static func weights(_ book: FriendsBook, sync: SyncService, more: @escaping () -> Void) -> WaitingItem {
        WaitingItem(
            id: "friends-weights", title: String(localized: "Friends will see your weights"),
            detail: String(localized: "Every set’s weight and reps, past workouts too"),
            button: String(localized: "OK"),
            mark: Image(systemName: "dumbbell").font(.topsetSymbolCard).foregroundStyle(Palette.ink2)
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge),
            more: more, onSeen: { book.toldAboutWeights() },
            open: {
                book.shareWeights()
                sync.schedule()
            })
    }

    /// "Maya challenged you", on Today and at the top of Friends: who, what it is on and until when.
    static func challenge(_ race: Race, open: @escaping () -> Void) -> WaitingItem {
        WaitingItem(
            id: race.id, title: RaceText.headline(race),
            detail: RaceText.terms(race, today: LocalDate.string(for: .now)), button: String(localized: "Answer"),
            mark: RaceFace(side: race.friend, size: WaitingRow.mark), open: open)
    }

    /// "Maya turned on Most miles", once: yes puts the lifter in it from the next one, and no is an answer too.
    static func automatic(_ state: FriendsState, colors: [String: PlateColor], book: AutomaticBook, sync: SyncService)
        -> WaitingItem?
    {
        for challenge in state.automatic.challenges where !challenge.answered && !challenge.on {
            guard let id = challenge.friends.first, let friend = state.tab.people.first(where: { $0.athleteID == id })
            else { continue }
            let answer = { (on: Bool) in
                book.set(challenge.kind, on: on)
                sync.schedule()
            }
            return WaitingItem(
                id: "automatic-\(challenge.kind.rawValue)",
                title: AutomaticText.asks(friend.displayName, challenge.kind), detail: AutomaticText.again(challenge),
                button: String(localized: "Join"),
                mark: FriendFace(
                    id: id, name: friend.displayName, size: WaitingRow.mark, color: colors[id]),
                decline: Decline(String(localized: "Not now")) { answer(false) }
            ) { answer(true) }
        }
        return nil
    }

    /// "You won January", which opens its cup.
    static func won(_ win: AutomaticChallengesRecord.Win, open: @escaping () -> Void) -> WaitingItem {
        WaitingItem(
            id: win.id, title: AutomaticText.title(win), detail: AutomaticText.detail(win),
            button: String(localized: "See"), mark: AutomaticPlate(kind: win.kind, size: WaitingRow.mark), open: open)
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
