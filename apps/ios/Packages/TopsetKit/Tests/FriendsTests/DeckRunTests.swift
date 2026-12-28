import Foundation
import Testing

@testable import Contracts
@testable import DesignSystem
@testable import Friends

@MainActor
@Suite("Through a deck of cards")
struct DeckRunTests {
    private let now = Date(timeIntervalSince1970: 1_798_396_000)

    @Test("a deck left part way carries on at the same card with the clock still running")
    func carriesOn() throws {
        let defaults = try #require(UserDefaults(suiteName: "deck-\(UUID().uuidString)"))
        #expect(DeckRun.read("chl_1", cards: 26, from: defaults, now: now) == nil)
        DeckRun(index: 8, startedAt: now).keep("chl_1", in: defaults)
        let later = now.addingTimeInterval(372)
        let run = try #require(DeckRun.read("chl_1", cards: 26, from: defaults, now: later))
        #expect(run.index == 8 && run.seconds(at: later) == 372)
        #expect(DeckRun.read("chl_2", cards: 26, from: defaults, now: later) == nil)
        #expect(DeckRun.read("chl_1", cards: 26, from: defaults, now: now.addingTimeInterval(90_000)) == nil)
        DeckRun.clear("chl_1", in: defaults)
        #expect(DeckRun.read("chl_1", cards: 26, from: defaults, now: later) == nil)
    }

    @Test("a card says its move and how many")
    func cards() {
        let king = PlayingCardRecord(suit: .hearts, rank: 13, reps: 10)
        #expect(DeckText.order(king) == "10 push-ups" && DeckText.count(8, of: 26) == "Card 9 of 26")
        #expect(DeckText.card(king) == PlayingCard(.hearts, "K", exerciseID: "push-up", reps: 10))
        #expect(DeckText.card(PlayingCardRecord(suit: .clubs, rank: 1, reps: 11)).suit == .clubs)
        for card in DeckText.fan { #expect(DrawingFeet.height(of: ExerciseIconMap.drawing(for: card.exerciseID)) > 0) }
    }

    @Test("a hang starts once there has been time to grab the bar")
    func hang() {
        #expect(HangScreen.held(from: now, at: now) == -5)
        #expect(HangScreen.held(from: now, at: now.addingTimeInterval(5.2)) == 0)
        #expect(HangScreen.held(from: now, at: now.addingTimeInterval(52.9)) == 47)
        #expect(HangScreen.held(from: now, at: now.addingTimeInterval(9000)) == HangScreen.longest)
    }
}
