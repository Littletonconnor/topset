import Foundation
import Testing

@testable import Store

@MainActor
@Suite("What Today offers a new lifter")
struct StarterRowTests {
    /// The cards for a lifter with a few years behind them on their first day here, but for `change`.
    private func shown(_ done: String = "", _ change: (inout StarterRow.Lifter) -> Void = { _ in }) -> [StarterRow] {
        var lifter = StarterRow.Lifter(
            logged: 0, broughtIn: false, isNew: false, basicsAnswered: true, hasFriends: false, hasAI: false)
        change(&lifter)
        return StarterRow.shown(done: done, lifter: lifter)
    }

    @Test("before the first workout it offers everything signing up doesn't ask, a friend first")
    func everything() {
        #expect(shown() == [.friends, .history, .practice, .gym, .ai])
    }

    @Test("someone in their first year has no other app to bring workouts from")
    func newLifter() {
        #expect(shown("", { $0.isNew = true }) == [.friends, .practice, .gym, .ai])
    }

    @Test("what they train for comes right after a friend, until they have said or settled in")
    func about() {
        #expect(shown("", { $0.basicsAnswered = false }) == [.friends, .about, .history, .practice, .gym, .ai])
        #expect(
            !shown(
                "",
                {
                    $0.basicsAnswered = false
                    $0.logged = 4
                }
            ).contains(.about))
    }

    @Test("each leaves once it is done")
    func leaves() {
        #expect(!shown("", { $0.logged = 1 }).contains(.practice))
        #expect(!shown("", { $0.hasFriends = true }).contains(.friends))
        #expect(!shown("", { $0.hasAI = true }).contains(.ai))
    }

    @Test("bringing in old workouts takes away only that card")
    func broughtIn() {
        #expect(shown("", { $0.broughtIn = true }) == [.friends, .practice, .gym, .ai])
    }

    @Test("after a few workouts only the friend is left, until there is one")
    func settled() {
        #expect(shown("", { $0.logged = 3 }) == [.friends, .history, .gym, .ai])
        #expect(shown("", { $0.logged = 4 }) == [.friends])
        #expect(
            shown(
                "",
                {
                    $0.logged = 4
                    $0.hasFriends = true
                }
            ).isEmpty)
    }

    @Test("a hidden card stays gone, and Undo brings back that one alone")
    func hidden() {
        let one = StarterRow.adding(.gym, to: "")
        #expect(shown(one) == [.friends, .history, .practice, .ai])
        #expect(StarterRow.adding(.gym, to: one) == one)
        let two = StarterRow.adding(.friends, to: one)
        #expect(shown(two) == [.history, .practice, .ai])
        #expect(StarterRow.removing(.friends, from: two) == one)
        #expect(StarterRow.removing(.gym, from: one).isEmpty)
    }

    @Test("once the account leaves the phone, the next person starts with all of them")
    func forgets() throws {
        let defaults = try #require(UserDefaults(suiteName: "starter-\(UUID().uuidString)"))
        defaults.set("gym,practice", forKey: StarterRow.doneKey)
        StarterRow.forget(in: defaults)
        #expect(defaults.string(forKey: StarterRow.doneKey) == nil)
    }
}
