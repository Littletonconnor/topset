import Foundation
import Store
import Testing
import Training

@testable import History

@MainActor
@Suite("Lift log: last time, set by set")
struct LiftLogTests {
    let traits = ExerciseTraits(tracking: .weightReps, loadingType: .barbell, laterality: .bilateral)

    func day(_ offset: Int) -> Date { Date(timeIntervalSince1970: 1_790_000_000 + Double(offset) * 86_400) }

    func set(_ load: Double, _ reps: Int, rpe: Double? = 8) -> SetInput {
        SetInput(type: .working, loadLb: load, reps: reps, rpe: rpe)
    }

    func history(_ sessions: [(Int, [SetInput])]) -> ExerciseHistory {
        ExerciseHistory(sessions.map { (id: "s\($0.0)", date: day($0.0), sets: $0.1) }, traits: traits)
    }

    @Test("no history: nothing to show")
    func empty() {
        let log = LiftLog(ExerciseHistory(sessions: []))
        #expect(log.last.isEmpty)
        #expect(log.lastDate == nil)
        #expect(log.heldText == nil)
    }

    @Test("one session: its sets with no arrows")
    func oneSession() {
        let log = LiftLog(history([(0, [set(250, 5, rpe: 7), set(245, 5, rpe: 7)])]))
        let states = log.last.map { $0.state }
        #expect(states == [.done(beat: false), .done(beat: false)])
    }

    @Test("last time marks each set that beat the same set the session before")
    func arrows() {
        let log = LiftLog(
            history([
                (0, [set(250, 5), set(245, 5), set(245, 5)]),
                (7, [set(265, 7), set(245, 5), set(240, 8)]),
            ]))
        let states = log.last.map { $0.state }
        #expect(states == [.done(beat: true), .done(beat: false), .done(beat: false)])
    }

    @Test("set 1 held three sessions gets its next step")
    func held() {
        let log = LiftLog(
            history([(0, [set(335, 7)]), (7, [set(335, 7)]), (14, [set(335, 7)])]))
        #expect(log.held == LiftLog.Held(loadLb: 335, reps: 7, sessions: 3))
        #expect(log.heldText?.contains("for 3 sessions") == true)
    }

    @Test("mid-workout: logged sets against last time, the next set, then the rest")
    func today() {
        let log = LiftLog(history([(0, [set(335, 7), set(285, 8), set(285, 8)])]), today: [set(335, 8)])
        let states = log.last.map { $0.state }
        #expect(states == [.done(beat: true), .next, .later])
        #expect(log.last[1].loadLb == 285)
    }
}
