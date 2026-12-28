import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// A result's page to open, by the result's id.
struct RaceResultRoute: Identifiable, Hashable {
    let id: String
}

/// How a challenge ended, over everything: the cup it gave with whoever won it in it, then how it went in its own
/// picture, and one tap to go again. One nobody won opens on the picture. Found by id in the phone's
/// copy: it opens by itself when a result is waiting, and from its notification, Today, Friends and Past challenges.
/// Opening it marks the result seen.
public struct RaceResultScreen: View {
    private let resultID: String
    private let sync: SyncService

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query private var states: [FriendsState]
    @State private var result: RaceResult?
    /// The cup it gave; nil where nobody won one, and once the lifter goes on to how it went.
    @State private var won: TrophyWon?
    @State private var leaders: Leaders?
    @State private var hasRead = false
    /// Everyone in it who is still a friend, so it can go again.
    @State private var friends: [Race.Side] = []
    @State private var isSent = false
    /// The faces set off once the picture is open.
    @State private var ready = false
    @State private var panelHeight: CGFloat = 240

    public init(resultID: String, sync: SyncService) {
        self.resultID = resultID
        self.sync = sync
    }

    public var body: some View {
        NavigationStack {
            Group {
                if let won, let result {
                    TrophyWonPage(won: won, leaders: leaders, light: TrailLight(at: .now)) {
                        if !friends.isEmpty {
                            RaceAgain(result: result, friends: friends, sync: sync, ink: .white, isSent: $isSent)
                        }
                        Button("See how it went") { self.won = nil }
                            .font(.topsetHeadline)
                            .buttonStyle(.plain)
                            .frame(minHeight: HitTarget.min)
                    }
                } else if let result {
                    page(result)
                } else {
                    RaceResultMissing(result: states.first?.challenges.past.first { $0.id == resultID })
                }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(role: .close) { dismiss() } }
            }
            .modifier(LeaderDestinations(sync: sync))
        }
        .pageWidth()
        // The standings are at dusk; the cup stands in the hour it is.
        .transformEnvironment(\.colorScheme) { if won == nil { $0 = .dark } }
        // The status bar too, which reads the window and not the environment.
        .preferredColorScheme(won == nil ? .dark : nil)
        .onChange(of: states.first?.version, initial: true) { read() }
        .task(id: showsPicture) {
            guard showsPicture else { return }
            try? await Task.sleep(for: .milliseconds(450))
            ready = true
        }
        .cue(trigger: hasRead) { _, _ in result?.outcome == .won ? .challengeWon : nil }
    }

    private var showsPicture: Bool { hasRead && won == nil }

    private func page(_ result: RaceResult) -> some View {
        RaceScene(
            kind: result.kind, sides: result.sides, game: result.game, ready: ready, light: .dusk, covered: panelHeight
        ) {
            RaceWords(title: result.title, detail: result.detail)
                // The scoreboard is a picture, so its numbers are read here.
                .accessibilityValue(
                    Text(verbatim: hasBoard(result) ? FeatText.spoken(result.sides, kind: result.kind) : ""))
        }
        .overlay(alignment: .bottom) {
            panel(result)
                .padding(.horizontal, Space.s3)
                .onGeometryChange(for: CGFloat.self) {
                    $0.size.height
                } action: {
                    panelHeight = $0 + Space.s6
                }
        }
    }

    private func hasBoard(_ result: RaceResult) -> Bool {
        FeatPicture.hasBoard(result.kind, sides: result.sides, game: result.game)
    }

    private func panel(_ result: RaceResult) -> some View {
        Card {
            VStack(spacing: Space.s3) {
                if !hasBoard(result) {
                    RaceStandings(kind: result.kind, sides: result.sides, inPanel: true, hasTeams: result.hasTeams)
                }
                if let wins = result.wins {
                    Text(verbatim: wins).font(.topsetHeadline).foregroundStyle(Palette.ink)
                }
                if let prize = result.playingFor { PlayedFor(prize) }
                if !friends.isEmpty {
                    RaceAgain(result: result, friends: friends, sync: sync, ink: Palette.ink, isSent: $isSent)
                }
                SecondaryButton("Done") { dismiss() }
            }
        }
    }

    private func read() {
        guard let state = states.first else { return }
        let past = state.challenges.past
        result = past.first { $0.id == resultID }
            .flatMap { RaceResult($0, past: past, colors: FriendsWeek.colors(state.tab.people)) }
        leaders = Leaders(state)
        let people = Set(state.tab.people.map(\.athleteID))
        friends = result?.others.filter { people.contains($0.id) } ?? []
        guard let result, !hasRead else { return }
        hasRead = true
        won = TrophyWon(result)
        if !state.seenResults.contains(resultID) { ChallengesBook(context: context).markSeen([resultID]) }
    }
}
