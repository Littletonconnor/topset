import Foundation
import Testing

@testable import Logging

@Suite("Rest bar")
struct RestDockTests {
    @Test("the fill is the share of rest left, never past full or below empty")
    func fraction() {
        #expect(RestDock.fraction(75, of: 150) == 0.5)
        #expect(RestDock.fraction(200, of: 150) == 1)
        #expect(RestDock.fraction(-3, of: 150) == 0)
        #expect(RestDock.fraction(30, of: 0) == 0)
    }

    @Test("the time rounds up, so 0:00 shows only once rest is over")
    func seconds() {
        #expect(RestDock.seconds(0.2) == 1)
        #expect(RestDock.seconds(0) == 0)
        #expect(RestDock.seconds(-4) == 0)
    }

    @Test("minutes and two-digit seconds")
    func clock() {
        #expect(RestDock.clock(84) == "1:24")
        #expect(RestDock.clock(5) == "0:05")
        #expect(RestDock.clock(240) == "4:00")
    }

    @Test("the bar says it is counting a rest, whatever follows it")
    func label() {
        #expect(RestDock.label(hasNext: true) == "Rest, then")
        #expect(RestDock.label(hasNext: false) == "Rest")
    }

    @Test("the big timer names the next lift only when it changes, then the plates")
    func nextDetails() {
        let next = UpNext(lift: "Back Squat", set: "Set 2 · 240 × 4 @ 8", figure: "240 × 4 @ 8")
        #expect(next.details(after: "Back Squat", plates: nil).isEmpty)
        #expect(next.details(after: "Back Squat", plates: "45 + 25") == ["45 + 25"])
        #expect(next.details(after: "Bench Press", plates: "45 + 25") == ["Back Squat", "45 + 25"])
        #expect(next.details(after: nil, plates: nil) == ["Back Squat"])
    }

    @Test("the bar is blue for a moment, then settles")
    func blueMoment() {
        #expect(RestDock.blueSeconds == 3)
        #expect(RestDock.blueSeconds < Int(RestDock.overLimit))
    }
}
