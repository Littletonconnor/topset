import Foundation
import Testing

@testable import Logging

@Suite("Hold timer")
struct HoldTimerTests {
    let tap = Date(timeIntervalSince1970: 1_000)

    @Test("a 3-2-1 lead-in runs before the hold counts")
    func leadIn() {
        let timer = HoldTimer(setID: "set_1", tappedAt: tap, targetS: 30)
        #expect(timer.countdown(at: tap) == 3)
        #expect(timer.countdown(at: tap.addingTimeInterval(1.2)) == 2)
        #expect(timer.countdown(at: tap.addingTimeInterval(2.5)) == 1)
        #expect(timer.countdown(at: tap.addingTimeInterval(3)) == nil)
        #expect(timer.held(at: tap.addingTimeInterval(2)) == 0)
    }

    @Test("the hold counts whole seconds and fills toward the plan")
    func counts() {
        let timer = HoldTimer(setID: "set_1", tappedAt: tap, targetS: 30)
        #expect(timer.held(at: tap.addingTimeInterval(3 + 15.7)) == 15)
        #expect(timer.progress(at: tap.addingTimeInterval(3 + 15)) == 0.5)
        #expect(timer.progress(at: tap.addingTimeInterval(3 + 45)) == 1)
        #expect(timer.reachesTargetAt == tap.addingTimeInterval(33))
    }

    @Test("a hold with no plan fills nothing")
    func noPlan() {
        let timer = HoldTimer(setID: "set_1", tappedAt: tap, targetS: nil)
        #expect(timer.progress(at: tap.addingTimeInterval(60)) == 0)
        #expect(timer.reachesTargetAt == nil)
    }
}
