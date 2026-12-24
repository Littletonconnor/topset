import Testing
import Training

@testable import History

@Suite("Session change")
struct SessionChangeTests {
    func set(_ load: Double?, _ reps: Int) -> SetInput { SetInput(type: .working, loadLb: load, reps: reps, rpe: 8) }

    @Test("heavier wins over reps; more reps at one weight; a lighter day reads plainly")
    func lifts() {
        #expect(SessionChange.between([set(100, 6)], [set(95, 8)]) == .up("+5 lb"))
        #expect(SessionChange.between([set(95, 8)], [set(95, 7)]) == .up("+1 rep"))
        #expect(SessionChange.between([set(95, 7), set(95, 6)], [set(95, 7)]) == .same)
        #expect(SessionChange.between([set(90, 7)], [set(95, 7)]) == .down("−5 lb"))
        #expect(SessionChange.between([set(95, 7)], nil) == .first)
        #expect(SessionChange.between([set(nil, 12)], [set(nil, 10)]) == .up("+2 reps"))
    }

    @Test("on an assisted lift less help is the gain, then more reps with the same help")
    func assisted() {
        func change(_ now: [SetInput], _ before: [SetInput]) -> SessionChange {
            SessionChange.between(now, before, assisted: true)
        }
        #expect(change([set(30, 8)], [set(40, 8)]) == .up("10 lb less help"))
        #expect(change([set(40, 8)], [set(30, 8)]) == .down("10 lb more help"))
        #expect(change([set(nil, 5)], [set(10, 8)]) == .up("10 lb less help"))
        #expect(change([set(50, 8), set(40, 9)], [set(40, 8)]) == .up("+1 rep"))
        #expect(SessionChange.between([set(30, 8)], nil, assisted: true) == .first)
    }

    @Test("a best shows PR only against a session before")
    func record() {
        #expect(SessionChange.up("+5 lb").marksRecord(true))
        #expect(SessionChange.same.marksRecord(true))
        #expect(!SessionChange.first.marksRecord(true))
        #expect(!SessionChange.up("+5 lb").marksRecord(false))
    }

    @Test("only a gain is green")
    func green() {
        #expect(SessionChange.up("+5 lb").isUp)
        #expect(!SessionChange.down("−5 lb").isUp)
        #expect(!SessionChange.same.isUp)
    }

    @Test("a hold compares its longest hold")
    func hold() {
        let now = [SetInput(type: .working, loadLb: nil, reps: nil, rpe: nil, durationS: 65)]
        let before = [SetInput(type: .working, loadLb: nil, reps: nil, rpe: nil, durationS: 55)]
        #expect(
            SessionChange.between(now, before, measure: .init(best: .longestHold, tracking: .time, scale: .short))
                == .up("+0:10"))
    }
}
