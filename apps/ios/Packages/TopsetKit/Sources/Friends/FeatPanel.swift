import Contracts
import DesignSystem
import Foundation
import Store
import SwiftUI

/// Counts a go on the phone, in a challenge counted on trust, and gives back what takes it back.
typealias CountGo = (ChallengeGo) -> () -> Void

/// Under the picture of a challenge on one thing: everyone's numbers unless
/// the scoreboard has them, what counts, and the button to have a go. Before
/// it starts, how it goes and who has answered.
struct FeatPanel: View {
    let race: Race
    let start: RaceStarts
    let count: CountGo
    /// Over a picture, so a long list scrolls inside it.
    var inPanel = false

    private enum Go: String, Identifiable {
        case hang, deck
        var id: String { rawValue }
    }

    @Environment(\.liveBarShown) private var liveBarShown
    @State private var adding = false
    @State private var going: Go?
    @State private var run: DeckRun?
    /// What was just counted, with Undo.
    @State private var counted: ToastMessage?

    var body: some View {
        VStack(spacing: Space.s3) {
            if hasWords { Card { words } }
            if canPlay { button }
        }
        // Above the panel, so the button for another go stays in reach.
        .overlay(alignment: .top) { Color.clear.frame(height: 0).toast($counted) }
        .sheet(isPresented: $adding) { AddPushUpsSheet { add(.add, $0) } }
        .fullScreenCover(item: $going) {
            readRun()
        } content: { go in
            switch go {
            case .hang: HangScreen(race: race) { add(.hang, $0) }
            case .deck: DeckScreen(race: race) { add(.deck, $0) }
            }
        }
        .onAppear(perform: readRun)
    }

    private func add(_ kind: ChallengeGo.Kind, _ amount: Int) {
        let go = ChallengeGo(kind, amount: amount)
        counted = .undo(FeatText.counted(go, kind: race.kind), undo: count(go))
    }

    private func readRun() { run = DeckRun.read(race.id, cards: race.game.deck.count) }

    private var hasBegun: Bool { race.stage == .on && race.from <= LocalDate.string(for: .now) }

    /// It is on, and nobody has got there.
    private var canPlay: Bool {
        hasBegun && !race.sides.contains { $0.isFirst || $0.isThere(race.kind, aim: race.game.aim) }
    }

    private var hasBoard: Bool { FeatPicture.hasBoard(race.kind, sides: race.sides, game: race.game) }

    private var hasWords: Bool {
        !hasBegun || !hasBoard || FeatText.note(race) != nil || race.playingFor != nil || !race.waiting.isEmpty
    }

    private var words: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            if !hasBegun {
                RaceSteps(kind: race.kind, aim: race.game.aim, isGroup: race.sides.count > 2)
                if !race.more.isEmpty { RacePeople(rows: RaceText.answers(race), inPanel: inPanel) }
            } else {
                if !hasBoard {
                    RacePeople(
                        rows: RaceStandings.rows(race.sides, waiting: race.waiting, kind: race.kind), inPanel: inPanel)
                }
                if let note = FeatText.note(race) {
                    Text(verbatim: note)
                        .font(.topsetFootnote)
                        .foregroundStyle(Palette.ink2)
                        // The scoreboard is a picture, so its numbers are read here.
                        .accessibilityLabel(
                            Text(verbatim: hasBoard ? "\(FeatText.spoken(race.sides, kind: race.kind)). \(note)" : note)
                        )
                }
            }
            if let prize = race.playingFor { PlayedFor(prize) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private var button: some View {
        switch race.kind {
        case .pushUps:
            PrimaryButton("Add push-ups", systemImage: "plus") { adding = true }
                .accessibilityHint(Text(verbatim: hasBoard ? FeatText.spoken(race.sides, kind: race.kind) : ""))
        case .hang: PrimaryButton("Hang now", systemImage: "play.fill") { going = .hang }
        case .deck: deck
        default: if !liveBarShown { training }
        }
    }

    /// What starts a workout or a run, which the bar at the foot of the app does while one is under way.
    @ViewBuilder
    private var training: some View {
        switch race.kind {
        case .mile: PrimaryButton("Start a run", systemImage: "figure.run", action: start.cardio)
        case .firstMiles: PrimaryButton("Start a walk or run", systemImage: "figure.walk", action: start.cardio)
        default: PrimaryButton("Start workout", systemImage: "play.fill", action: start.workout)
        }
    }

    @ViewBuilder
    private var deck: some View {
        let cards = race.game.deck.count
        if let run {
            PrimaryButton(
                String(localized: "Carry on"), systemImage: "play.fill", detail: DeckText.count(run.index, of: cards)
            ) { going = .deck }
            CardButton("Start over", .gray) {
                DeckRun.clear(race.id)
                going = .deck
            }
        } else if cards > 0 {
            PrimaryButton(
                race.me.best == nil ? String(localized: "Turn the first card") : String(localized: "Go again"),
                systemImage: "suit.spade.fill", detail: nil
            ) { going = .deck }
        }
    }
}
