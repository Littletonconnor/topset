import SwiftUI
import Testing

@testable import Logging

@MainActor
@Suite("Where the live workout's pager rests")
struct PagerPlaceTests {
    @Test("the page is the one nearest the screen, and none before it is laid out")
    func page() {
        #expect(PagerPlace.page(offset: 0, width: 402) == 0)
        #expect(PagerPlace.page(offset: 804, width: 402) == 2)
        #expect(PagerPlace.page(offset: 390, width: 402) == 1)
        #expect(PagerPlace.page(offset: 0, width: 0) == nil)
    }

    @Test("it is away only once it rests on another lift's page")
    func away() {
        let place = PagerPlace()
        #expect(!place.isAway(from: 1))
        place.page = 0
        #expect(place.isAway(from: 1))
        #expect(!place.isAway(from: 0))
        place.moved(.animating)
        #expect(!place.isAway(from: 1))
        place.moved(.idle)
        #expect(place.isAway(from: 1))
    }

    @Test("a page the lifter swiped to is theirs, until another lift is asked for")
    func swiped() {
        let place = PagerPlace()
        place.page = 2
        for phase in [ScrollPhase.interacting, .decelerating, .idle] { place.moved(phase) }
        #expect(!place.isAway(from: 1))
        place.startFollowing()
        #expect(place.isAway(from: 1))
    }
}
