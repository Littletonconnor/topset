import Contracts
import DesignSystem
import Foundation
import SwiftUI
import Training

/// A deck against the clock: one card at a time with its move and how many,
/// until the last one. The clock runs on when the lifter leaves, and the deck waits where it was.
struct DeckScreen: View {
    let race: Race
    /// Seconds for the whole deck.
    let onFinish: (Int) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var run = DeckRun()
    @State private var covered: CGFloat = 200

    private var cards: [PlayingCardRecord] { race.game.deck }

    var body: some View {
        NavigationStack {
            Group {
                if cards.indices.contains(run.index) { scene(cards[run.index]) }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(role: .close) { dismiss() } }
            }
        }
        .pageWidth()
        .keepsScreenOn()
        .onAppear {
            run = DeckRun.read(race.id, cards: cards.count) ?? DeckRun()
            run.keep(race.id)
        }
        .cue(.selection, trigger: run.index)
    }

    private func scene(_ card: PlayingCardRecord) -> some View {
        let light = TrailLight(at: .now)
        return SkyScene(light: light, covered: covered) {
            VStack(spacing: Space.s1) {
                Text(verbatim: DeckText.count(run.index, of: cards.count)).font(.topsetFootnote)
                Text(verbatim: DeckText.order(card)).font(.topsetLargeTitle)
            }
            .trailInk(light)
            .multilineTextAlignment(.center)
            .padding(.horizontal, Space.s4)
            .accessibilityElement(children: .combine)
        } picture: { place in
            CardDeck(top: DeckText.card(card), left: cards.count - run.index - 1, light: light, place: place)
        }
        .picturePanel(covered: $covered) {
            VStack(spacing: Space.s3) {
                Card { times }
                PrimaryButton(isLast ? "Finish" : "Next card", action: next)
            }
        }
    }

    private var isLast: Bool { run.index == cards.count - 1 }

    private var times: some View {
        HStack(alignment: .firstTextBaseline) {
            TimelineView(.periodic(from: run.startedAt, by: 1)) { timeline in
                time(run.seconds(at: timeline.date), String(localized: "Your time"))
            }
            Spacer(minLength: Space.s3)
            if let leader { time(leader.best ?? 0, FeatText.time(of: leader)) }
        }
    }

    /// Whoever has the time to beat.
    private var leader: Race.Side? {
        race.sides.filter { $0.best != nil }.min { ($0.best ?? 0) < ($1.best ?? 0) }
    }

    private func time(_ seconds: Int, _ whose: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(verbatim: FigureText.duration(seconds)).numberStyle(.md).foregroundStyle(Palette.ink)
            Text(verbatim: whose).font(.topsetFootnote).foregroundStyle(Palette.ink2)
        }
        .accessibilityElement(children: .combine)
    }

    private func next() {
        guard isLast else {
            Motion.animate(.enter) { run.index += 1 }
            run.keep(race.id)
            return
        }
        onFinish(run.seconds(at: .now))
        DeckRun.clear(race.id)
        dismiss()
    }
}
