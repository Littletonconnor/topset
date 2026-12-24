import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// What friends are waiting on the lifter for, handed to Today's Waiting on
/// you list as rows: a race that just ended, a race to answer, and a friend
/// asking whether they ran together. Home draws the list; what each row opens
/// is here.
public struct FriendsWaiting: View {
    private let sync: SyncService
    private let list: ([WaitingItem]) -> AnyView

    @Query private var states: [FriendsState]
    @State private var answering: Race?
    @State private var asked: RanWithAskRecord?
    @State private var revealing: RaceResultRoute?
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
        let items = states.first.map(items(in:)) ?? []
        // Opening a result takes its row away, so the page it opened keeps the stack here until it closes.
        if !items.isEmpty || answering != nil || asked != nil || revealing != nil {
            VStack(spacing: 0) { list(items) }
                .onAppear { own = OwnWeek.read(in: context) }
                .sheet(item: $answering) { race in RaceInviteSheet(race: race, sync: sync) }
                .sheet(item: $asked) { ask in RanWithAskSheet(ask: ask, sync: sync) }
                .fullScreenCover(item: $revealing) { route in RaceResultScreen(resultID: route.id, sync: sync) }
        } else {
            list([])
        }
    }

    /// Only reads the week when something waits, so Today costs nothing extra without it.
    private func items(in state: FriendsState) -> [WaitingItem] {
        let challenges = state.challenges
        let asks = state.runsTogether.asks
        let result = FriendsHome.unseen(
            challenges, seen: state.seenResults, today: LocalDate.string(for: .now))
        guard !challenges.invites.isEmpty || !asks.isEmpty || result != nil else { return [] }
        let week = FriendsWeek(
            tab: state.tab, own: own, monday: FriendsWeek.monday(), sharesDays: state.sharing.days)
        let races = challenges.invites.compactMap { Race($0, week: week) }.filter { $0.stage == .asked }
        return (result.map { [item($0, colors: week.colors)] } ?? []) + races.map { item($0) }
            + asks.map { item($0, color: week.colors[$0.fromID]) }
    }

    private func item(_ result: ChallengeResultRecord, colors: [String: PlateColor]) -> WaitingItem {
        let friend = result.members.first { !$0.me }
        return WaitingItem(
            id: result.id, title: ChallengeArrival.title(result), detail: String(localized: "See how it went"),
            button: String(localized: "See"), open: { revealing = RaceResultRoute(id: result.id) }
        ) {
            if let friend {
                FriendFace(
                    id: friend.athleteID, name: friend.displayName, size: WaitingRow.mark,
                    color: colors[friend.athleteID] ?? .red)
            }
        }
    }

    private func item(_ race: Race) -> WaitingItem {
        WaitingItem(
            id: race.id, title: String(localized: "\(race.friend.firstName) wants to race"),
            detail: "\(RaceText.name(race.kind)) · \(RaceText.rule(race.kind))", button: String(localized: "Answer"),
            open: { answering = race }
        ) { RaceFace(side: race.friend, size: WaitingRow.mark) }
    }

    private func item(_ ask: RanWithAskRecord, color: PlateColor?) -> WaitingItem {
        WaitingItem(
            id: ask.id, title: RanWithText.ask(ask), detail: RanWithText.run(ask),
            button: String(localized: "Answer"), open: { asked = ask }
        ) { FriendFace(id: ask.fromID, name: ask.fromName, size: WaitingRow.mark, color: color) }
    }
}

/// The invite itself: where the two of you stand, and I'm in or Not now.
/// Either answer closes it.
private struct RaceInviteSheet: View {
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
        .presentationDetents(typeSize.isAccessibilitySize ? [.large] : [.medium])
        .onChange(of: isAsked) { _, asked in
            if !asked { dismiss() }
        }
    }
}
