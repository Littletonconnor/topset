import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// What a friend is waiting on the lifter for, right under Today's workout
/// beside a check-in and an AI's draft: a race to answer, and a race that just
/// ended. Takes no space with nothing waiting.
public struct FriendsWaitingSection: View {
    private let sync: SyncService

    @Query private var states: [FriendsState]
    @State private var answering: Race?
    @State private var revealing: RaceResultRoute?
    @State private var own = OwnWeek()
    @Environment(\.modelContext) private var context

    /// - Parameter sync: sends the lifter's answer.
    public init(sync: SyncService) {
        self.sync = sync
    }

    public var body: some View {
        let waiting = states.first.map(found(in:)) ?? .nothing
        // Opening a result takes its row away, so the page it opened keeps the stack here until it closes.
        if !waiting.isEmpty || answering != nil || revealing != nil {
            VStack(spacing: Space.s3) {
                ForEach(waiting.invites) { race in
                    RaceInviteRow(race: race) { answering = race }
                }
                if let result = waiting.result {
                    RaceResultRow(result: result, colors: waiting.colors) {
                        revealing = RaceResultRoute(id: result.id)
                    }
                }
            }
            .onAppear { own = OwnWeek.read(in: context) }
            .sheet(item: $answering) { race in RaceInviteSheet(race: race, sync: sync) }
            .fullScreenCover(item: $revealing) { route in RaceResultScreen(resultID: route.id, sync: sync) }
        }
    }

    private struct Waiting {
        let invites: [Race]
        let result: ChallengeResultRecord?
        let colors: [String: PlateColor]

        static let nothing = Waiting(invites: [], result: nil, colors: [:])
        var isEmpty: Bool { invites.isEmpty && result == nil }
    }

    /// Only reads the week when a race asks for it, so Today costs nothing extra without one.
    private func found(in state: FriendsState) -> Waiting {
        let challenges = state.challenges
        let result = FriendsHome.unseen(
            challenges, seen: state.seenResults, today: LocalDate.string(for: .now))
        guard !challenges.invites.isEmpty || result != nil else { return .nothing }
        let week = FriendsWeek(
            tab: state.tab, own: own, monday: FriendsWeek.monday(), sharesDays: state.sharing.days)
        return Waiting(
            invites: challenges.invites.compactMap { Race($0, week: week) }.filter { $0.stage == .asked },
            result: result, colors: week.colors)
    }
}

/// "Maya wants to race" as a row, built like a check-in's: who, what wins it and one pill.
struct RaceInviteRow: View {
    let race: Race
    let onOpen: () -> Void

    var body: some View {
        HStack(spacing: Space.s3) {
            RaceFace(side: race.friend, size: 36)
            SideBySide {
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(race.friend.firstName) wants to race").font(.topsetHeadline).foregroundStyle(Palette.ink)
                    Text(verbatim: "\(RaceText.name(race.kind)) · \(RaceText.rule(race.kind))")
                        .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            } trailing: {
                Button("Answer", action: onOpen).buttonStyle(.pillProminent)
            }
        }
        .padding(.vertical, Space.s1)
        .padding(.leading, Space.s4)
        .padding(.trailing, Space.s3)
        .contentShape(.rect)
        .onTapGesture(perform: onOpen)
        // One element: the row reads as its text, and its one action is the button.
        .accessibilityElement(children: .combine)
        .cardSurface()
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
