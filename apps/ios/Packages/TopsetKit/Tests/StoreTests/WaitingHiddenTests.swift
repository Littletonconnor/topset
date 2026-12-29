import Foundation
import Testing

@testable import Store

@Suite("Cards hidden from Waiting on you")
struct WaitingHiddenTests {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)
    private func days(_ count: Double) -> Date { now.addingTimeInterval(count * 86_400) }

    @Test("a hidden card stays away, and only that one")
    func hides() {
        let hidden = WaitingHidden(WaitingHidden(nil).adding("reminder", at: now).stored)
        #expect(hidden.has("reminder", for: nil, at: days(300)))
        #expect(!hidden.has("week-prg_1-3", for: nil, at: now))
    }

    @Test("one that goes on needing the lifter asks again once its days are up")
    func comesBack() {
        let hidden = WaitingHidden(nil).adding("sign-in", at: now)
        #expect(hidden.has("sign-in", for: 7, at: days(6)))
        #expect(!hidden.has("sign-in", for: 7, at: days(7)))
    }

    @Test("Undo brings it back")
    func undo() {
        let hidden = WaitingHidden(nil).adding("a", at: now).adding("b", at: now).removing("a")
        #expect(hidden.ids == ["b"])
    }

    @Test("a year on, an old one is forgotten")
    func forgets() {
        #expect(WaitingHidden(nil).adding("old", at: now).adding("new", at: days(366)).ids == ["new"])
    }

    @Test("it is kept with the lifter's account")
    func kept() {
        #expect(KeptKeys.isKept(WaitingHidden.key))
    }
}
