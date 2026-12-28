import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// A result's page to open, by the result's id.
struct RaceResultRoute: Identifiable, Hashable {
    let id: String
}

/// How a challenge ended, over everything. The first time one the lifter won is opened, the cup it gave;
/// otherwise who won and by how much in its own picture, and one tap to go again. Found by id in the phone's
/// copy, from its notification, Today, Friends and Past challenges. Closing it
/// marks the result seen.
public struct RaceResultScreen: View {
    private let resultID: String
    private let sync: SyncService

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query private var states: [FriendsState]
    @State private var result: RaceResult?
    /// The cup it gave, the first time a challenge won is opened.
    @State private var won: TrophyWon?
    @State private var leaders: Leaders?
    @State private var hasRead = false
    /// Everyone in it who is still a friend, so it can go again.
    @State private var friends: [Race.Side] = []
    @State private var again = Again.offered
    @State private var refusal: String?
    /// The faces set off once the page is open.
    @State private var ready = false
    @State private var panelHeight: CGFloat = 240

    private enum Again { case offered, sending, sent }

    public init(resultID: String, sync: SyncService) {
        self.resultID = resultID
        self.sync = sync
    }

    public var body: some View {
        NavigationStack {
            Group {
                if let won {
                    TrophyWonPage(won: won, leaders: leaders, light: TrailLight(at: .now), onDone: close)
                } else if let result {
                    page(result)
                } else {
                    RaceResultMissing(result: states.first?.challenges.past.first { $0.id == resultID })
                }
            }
            .toolbar {
                if won == nil {
                    ToolbarItem(placement: .cancellationAction) { Button(role: .close, action: close) }
                }
            }
            .modifier(LeaderDestinations(sync: sync))
        }
        .pageWidth()
        // The standings are at dusk; the cup stands in the hour it is.
        .transformEnvironment(\.colorScheme) { if won == nil { $0 = .dark } }
        // The status bar too, which reads the window and not the environment.
        .preferredColorScheme(won == nil ? .dark : nil)
        .onChange(of: states.first?.version, initial: true) { read() }
        .task {
            try? await Task.sleep(for: .milliseconds(450))
            ready = true
        }
        .cue(trigger: ready) { _, _ in result?.outcome == .won ? .challengeWon : nil }
    }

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
                if let refusal {
                    Text(verbatim: refusal).font(.topsetFootnote).foregroundStyle(Palette.attention)
                }
                if !friends.isEmpty {
                    if again == .sent {
                        Label(RaceResult.sent(friends), systemImage: "checkmark")
                            .font(.topsetHeadline)
                            .foregroundStyle(Palette.ink)
                            .frame(minHeight: HitTarget.button)
                    } else {
                        PrimaryButton(RaceResult.again(friends, of: result.others), detail: nil) {
                            race(result)
                        }
                        .working(again == .sending)
                    }
                }
                SecondaryButton("Done", action: close)
            }
        }
    }

    private func read() {
        guard let state = states.first else { return }
        result = state.challenges.past.first { $0.id == resultID }
            .flatMap { RaceResult($0, past: state.challenges.past, colors: FriendsWeek.colors(state.tab.people)) }
        leaders = Leaders(state)
        if !hasRead, let result {
            hasRead = true
            won = state.seenResults.contains(resultID) ? nil : TrophyWon(result)
        }
        let people = Set(state.tab.people.map(\.athleteID))
        friends = result?.others.filter { people.contains($0.id) } ?? []
    }

    /// The same again from today, one tap.
    private func race(_ result: RaceResult) {
        again = .sending
        var spec = ChallengeSpecRecord(
            result.kind, aim: result.game.aim, friends: friends.map(\.id), dates: result.again)
        // A rematch is the same people; without someone it is a new challenge.
        spec.rematchOf = friends.count == result.others.count ? result.challengeID : nil
        spec.headStart = result.hadHeadStart
        spec.playingFor = result.playingFor
        Task { [spec] in
            let answer = await sync.startChallenge(spec)
            refusal = RaceText.refusal(answer)
            again = refusal == nil ? .sent : .offered
        }
    }

    private func close() {
        ChallengesBook(context: context).markSeen([resultID])
        dismiss()
    }
}
