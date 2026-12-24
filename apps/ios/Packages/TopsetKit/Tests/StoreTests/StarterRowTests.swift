import Foundation
import Testing

@testable import Store

@MainActor
@Suite("What Today offers a new lifter")
struct StarterRowTests {
    private func shown(_ done: String = "", workouts: Int = 0, isNew: Bool = false, hasAI: Bool = false)
        -> [StarterRow]
    {
        StarterRow.shown(done: done, workouts: workouts, isNew: isNew, hasAI: hasAI)
    }

    @Test("before the first workout it offers everything setup no longer asks")
    func everything() {
        #expect(shown() == [.practice, .history, .gym, .ai])
    }

    @Test("someone in their first year has no other app to bring workouts from")
    func newLifter() {
        #expect(shown(isNew: true) == [.practice, .gym, .ai])
    }

    @Test("a real workout does away with the practice one, and a connected AI with connecting")
    func leaves() {
        #expect(shown(workouts: 1) == [.history, .gym, .ai])
        #expect(!shown(hasAI: true).contains(.ai))
    }

    @Test("after a few workouts it is gone, hidden or not")
    func settled() {
        #expect(!shown(workouts: 3).isEmpty)
        #expect(shown(workouts: 4).isEmpty)
    }

    @Test("a row done stays gone, and Hide does it for all of them")
    func done() {
        let one = StarterRow.adding([.gym], to: "")
        #expect(shown(one) == [.practice, .history, .ai])
        #expect(StarterRow.adding([.gym], to: one) == one)
        #expect(shown(StarterRow.adding(StarterRow.allCases, to: one)).isEmpty)
    }

    @Test("once the account leaves the phone, the next person starts with all of them")
    func forgets() throws {
        let defaults = try #require(UserDefaults(suiteName: "starter-\(UUID().uuidString)"))
        defaults.set("gym,practice", forKey: StarterRow.doneKey)
        StarterRow.forget(in: defaults)
        #expect(defaults.string(forKey: StarterRow.doneKey) == nil)
    }
}
