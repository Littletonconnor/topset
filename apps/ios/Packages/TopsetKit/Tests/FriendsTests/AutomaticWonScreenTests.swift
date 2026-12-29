import Contracts
import Foundation
import Testing

@testable import Friends
@testable import Store

@MainActor
@Suite("A month won")
struct AutomaticWonScreenTests {
    @Test("waits until it is seen, or until the next month is over")
    func unseen() {
        let state = FriendsState(at: .now)
        let win = AutomaticChallengesRecord.Win(kind: .miles, month: "2026-11-01", weeksWon: 3, weeks: 4)
        state.apply(AutomaticChallengesRecord(challenges: [], wins: [win]))
        #expect(AutomaticWonScreen.unseen(state, today: "2026-12-08") == win)
        #expect(AutomaticWonScreen.unseen(state, today: "2026-12-31") == win)
        #expect(AutomaticWonScreen.unseen(state, today: "2027-01-08") == nil)
        #expect(AutomaticWonScreen.unseen(state, hidden: [win.id], today: "2026-12-08") == nil)
        state.markSeen([win.id])
        #expect(AutomaticWonScreen.unseen(state, today: "2026-12-08") == nil)
    }
}
