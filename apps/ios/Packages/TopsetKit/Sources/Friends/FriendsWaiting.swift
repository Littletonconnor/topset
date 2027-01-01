import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// What friends are waiting on the lifter for, handed to the Waiting on you shelf on Today and at the top of Friends
/// as cards: a challenge that just ended, a record taken from a friend, a challenge to answer, a friend asking whether
/// they ran together, someone asking to be friends, and once each, that friends will see their weights and that friends
/// of friends can find them. The caller draws the shelf; what each card opens
/// is here.
public struct FriendsWaiting: View {
    private let sync: SyncService
    private let list: ([WaitingItem]) -> AnyView

    @Query private var states: [FriendsState]
    /// What the lifter took away with ✕.
    @AppStorage(WaitingHidden.key) private var hiddenWaiting: Data?
    @State private var answering: Race?
    @State private var asked: RanWithAskRecord?
    @State private var adding: FriendAskRecord?
    @State private var revealing: RaceResultRoute?
    /// A record just taken from a friend, and the one whose page is open.
    @State private var taken: RecordTaken?
    @State private var showing: RecordTaken?
    /// The month won whose page is open.
    @State private var won: AutomaticChallengesRecord.Win?
    /// What friends see, opened from the card about weights.
    @State private var showsSharing = false
    @State private var own = OwnWeek()
    @Environment(\.modelContext) private var context

    /// - Parameters:
    ///   - sync: sends the lifter's answers.
    ///   - list: draws these cards among everything else that is waiting.
    public init(sync: SyncService, list: @escaping ([WaitingItem]) -> AnyView) {
        self.sync = sync
        self.list = list
    }

    public var body: some View {
        waiting.onChange(of: states.first?.version, initial: true) {
            readTaken()
            let book = FriendsBook(context: context)
            let shares = book.shareWeightsOnceTold()
            if book.letFriendsOfFriendsFindOnceTold() || shares { sync.schedule() }
        }
        .onChange(of: hiddenWaiting) { readTaken() }
    }

    private func readTaken() {
        taken = states.first.flatMap { RecordTaken.unseen($0, but: WaitingHidden(hiddenWaiting)) }
    }

    @ViewBuilder
    private var waiting: some View {
        let items = states.first.map { rows(for: $0) } ?? []
        // Opening a result takes its card away, so the page it opened keeps the stack here until it closes.
        if !items.isEmpty || isOpen {
            VStack(spacing: 0) { list(items) }
                .onAppear { own = OwnWeek.read(in: context, for: states.first?.challenges ?? .empty) }
                .sheet(item: $answering) { race in
                    RaceInviteSheet(race: race) {
                        await sync.acceptChallenge(race.id)
                    } onDecline: {
                        ChallengesBook(context: context).decline(race.id)
                        sync.schedule()
                    }
                }
                .sheet(item: $asked) { ask in RanWithAskSheet(ask: ask, sync: sync) }
                .sheet(item: $adding) { ask in FriendAskSheet(ask: ask, sync: sync) }
                .sheet(isPresented: $showsSharing) { FriendSharingSheet(sync: sync) }
                .fullScreenCover(item: $showing) { RecordTakenScreen(taken: $0) }
                .fullScreenCover(item: $won) { AutomaticWonScreen(win: $0, sync: sync) }
                .fullScreenCover(item: $revealing) { route in RaceResultScreen(resultID: route.id, sync: sync) }
        } else {
            list([])
        }
    }

    private var isOpen: Bool {
        answering != nil || asked != nil || adding != nil || revealing != nil || showing != nil || showsSharing
            || won != nil
    }

    /// Only reads the week when something waits, so Today costs nothing extra without it.
    private func rows(for state: FriendsState) -> [WaitingItem] {
        let hidden = WaitingHidden(hiddenWaiting)
        // The one after a hidden one shows in its place.
        let challenges = state.challenges
        let asks = state.runsTogether.asks
        let adds = state.tab.asks ?? []
        let today = LocalDate.string(for: .now)
        let result = FriendsHome.unseen(challenges, seen: state.seenResults.union(hidden.ids), today: today)
        let month = AutomaticWonScreen.unseen(state, hidden: hidden.ids, today: today)
        let colors = FriendsWeek.colors(state.tab.people)
        let automatic = WaitingItem.automatic(
            state, colors: colors, hidden: hidden
        ) { kind, on in
            AutomaticBook(context: context).set(kind, on: on)
            sync.schedule()
        }
        guard
            !challenges.invites.isEmpty || !asks.isEmpty || result != nil || taken != nil || state.tellsAboutWeights
                || month != nil || automatic != nil || !adds.isEmpty || state.tellsAboutFriendsOfFriends
        else { return [] }
        let week = FriendsWeek(
            tab: state.tab, own: own, monday: FriendsWeek.monday(), sharesDays: state.sharing.days)
        let races = challenges.invites.compactMap { Race($0, week: week) }.filter { $0.stage == .asked }
        var rows: [WaitingItem] = []
        if let result {
            rows.append(.result(result, colors: week.colors) { revealing = RaceResultRoute(id: result.id) })
        }
        if let month {
            rows.append(.won(month, name: state.tab.people.first(where: \.me)?.displayName ?? "") { won = month })
        }
        if let taken { rows.append(.record(taken) { showing = taken }) }
        for race in races { rows.append(.challenge(race) { answering = race }) }
        for ask in adds { rows.append(.friendAsk(ask) { adding = ask }) }
        if let automatic { rows.append(automatic) }
        for ask in asks { rows.append(item(ask, color: week.colors[ask.fromID])) }
        if state.tellsAboutWeights {
            rows.append(.weights(FriendsBook(context: context), sync: sync) { showsSharing = true })
        }
        if state.tellsAboutFriendsOfFriends {
            rows.append(.friendsOfFriends(FriendsBook(context: context), sync: sync) { showsSharing = true })
        }
        return rows.filter { !hidden.has($0.id, for: $0.hiddenDays) }
    }

    private func item(_ ask: RanWithAskRecord, color: PlateColor?) -> WaitingItem {
        WaitingItem(
            id: ask.id, title: RanWithText.ask(ask), detail: RanWithText.run(ask),
            button: String(localized: "See run"),
            picture: .person { FriendFace(id: ask.fromID, name: ask.fromName, size: $0, color: color) }
        ) { asked = ask }
    }
}

extension WaitingItem {
    /// "You took a record from Riley".
    static func record(_ taken: RecordTaken, open: @escaping () -> Void) -> WaitingItem {
        let passed = taken.board.rows.first { !$0.person.me }?.person
        return WaitingItem(
            id: taken.cardID, title: RecordText.took(taken.board), detail: RecordText.name(taken.board),
            button: String(localized: "See"),
            picture: .person { LeaderFace(person: passed ?? taken.board.holder.person, size: $0) },
            open: open)
    }

    /// Tells a lifter whose weights are still off that friends will see them. A tap on the card opens
    /// What friends see; OK shares them now, and otherwise they show a day after this was on screen.
    static func weights(_ book: FriendsBook, sync: SyncService, more: @escaping () -> Void) -> WaitingItem {
        WaitingItem(
            id: "friends-weights", title: String(localized: "Friends will see your weights"),
            detail: String(localized: "Every set’s weight and reps, past workouts too"),
            button: String(localized: "OK"),
            picture: .lift("dumbbell-curl"),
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
            detail: RaceText.terms(race, today: LocalDate.string(for: .now)),
            button: String(localized: "See challenge"),
            picture: .person { RaceFace(side: race.friend, size: $0) }, open: open)
    }

    /// "Maya turned on Most miles", once: yes puts the lifter in it from the next one, and no is an answer too.
    static func automatic(
        _ state: FriendsState, colors: [String: PlateColor], hidden: WaitingHidden,
        answer: @escaping (AutomaticChallengesRecord.Kind, Bool) -> Void
    ) -> WaitingItem? {
        for challenge in state.automatic.challenges where !challenge.answered && !challenge.on {
            let card = "automatic-\(challenge.kind.rawValue)"
            if hidden.has(card, for: nil) { continue }
            guard let id = challenge.friends.first, let friend = state.tab.people.first(where: { $0.athleteID == id })
            else { continue }
            return WaitingItem(
                id: card,
                title: AutomaticText.asks(friend.displayName, challenge.kind), detail: AutomaticText.again(challenge),
                button: String(localized: "Join"),
                picture: .person { FriendFace(id: id, name: friend.displayName, size: $0, color: colors[id]) },
                decline: Decline(String(localized: "Not now")) { answer(challenge.kind, false) }
            ) { answer(challenge.kind, true) }
        }
        return nil
    }

    /// "You won January", which opens its cup.
    /// - Parameter name: the lifter's, for their face.
    static func won(_ win: AutomaticChallengesRecord.Win, name: String, open: @escaping () -> Void) -> WaitingItem {
        WaitingItem(
            id: win.id, title: AutomaticText.title(win), detail: AutomaticText.detail(win),
            button: String(localized: "See"),
            picture: .cup(win.kind.trophy.mark, winners: ["me"]) { id, size in
                FriendFace(id: id, name: name, me: true, size: size, color: .blue)
            }, open: open)
    }
}

extension WaitingItem {
    /// A challenge that just ended: "Riley won Walks and runs, by 4.5 mi", with whoever won it in its cup. A tie, and
    /// one nobody won, has the friend it was with.
    static func result(
        _ result: ChallengeResultRecord, colors: [String: PlateColor], open: @escaping () -> Void
    ) -> WaitingItem {
        let race = RaceResult(result, past: [], colors: colors)
        return WaitingItem(
            id: result.id, title: ChallengeText.outcome(result), detail: detail(race),
            button: String(localized: "See"), picture: picture(race, lift: result.exerciseID), open: open)
    }

    /// How it was won, or whom it was with where the title says all there is. Nothing for a game the one friend in it
    /// won, whom the title names already.
    private static func detail(_ race: RaceResult?) -> String {
        guard let race else { return String(localized: "See how it went") }
        let names = RaceText.who(race.others)
        if race.outcome == .won, !race.kind.isTogether { return String(localized: "against \(names)") }
        guard race.kind.isGame || race.kind.isFeat else { return race.detail }
        let isNamed = race.others.count == 1 && race.winners.map(\.id) == race.others.map(\.id)
        return isNamed ? "" : String(localized: "with \(names)")
    }

    private static func picture(_ race: RaceResult?, lift: String?) -> WaitingPicture {
        guard let race else { return .lift(lift ?? "back-squat") }
        guard let won = TrophyWon(race) else {
            return .person { RaceFace(side: race.friend, size: $0) }
        }
        return .cup(won.mark, winners: won.winners.map(\.id)) { id, size in
            if let side = won.winners.first(where: { $0.id == id }) { RaceFace(side: side, size: size) }
        }
    }
}
