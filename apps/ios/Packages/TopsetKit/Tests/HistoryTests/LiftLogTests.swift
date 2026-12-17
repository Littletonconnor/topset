import Foundation
import Store
import Testing
import Training

@testable import History

@MainActor
@Suite("Lift log: last time and every session on one scale")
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
        #expect(log.rows.isEmpty)
        #expect(log.gainText == nil)
    }

    @Test("one session: its sets with no arrows, one row, no gain")
    func oneSession() {
        let log = LiftLog(history([(0, [set(250, 5, rpe: 7), set(245, 5, rpe: 7)])]))
        #expect(log.last.map(\.state) == [.done(beat: false), .done(beat: false)])
        #expect(log.rows.count == 1)
        #expect(log.rows.first?.isRecord == false)
        #expect(log.gainLb == nil)
    }

    @Test("last time marks each set that beat the same set the session before")
    func arrows() {
        let log = LiftLog(
            history([
                (0, [set(250, 5), set(245, 5), set(245, 5)]),
                (7, [set(265, 7), set(245, 5), set(240, 8)]),
            ]))
        #expect(log.last.map(\.state) == [.done(beat: true), .done(beat: false), .done(beat: false)])
        #expect(log.rows.first?.isRecord == true)
        #expect(log.gainIsUp)
    }

    @Test("set 1 held three sessions gets its next step")
    func held() {
        let log = LiftLog(
            history([(0, [set(335, 7)]), (7, [set(335, 7)]), (14, [set(335, 7)])]))
        #expect(log.held == LiftLog.Held(loadLb: 335, reps: 7, sessions: 3))
        #expect(log.heldText?.contains("for 3 sessions") == true)
    }

    @Test("three weeks away puts an Off row between the sessions")
    func off() {
        let log = LiftLog(history([(0, [set(300, 5)]), (35, [set(300, 6)])]))
        #expect(log.rows.map(\.kind) == [.session, .off(weeks: 4), .session])
    }

    @Test("mid-workout: logged sets against last time, the next set, then the rest; today joins the list")
    func today() {
        let log = LiftLog(
            history([(0, [set(335, 7), set(285, 8), set(285, 8)])]), traits: traits,
            today: ([set(335, 8)], day(7)))
        #expect(log.last.map(\.state) == [.done(beat: true), .next, .later])
        #expect(log.last[1].loadLb == 285)
        #expect(log.rows.first?.kind == .today)
        #expect(log.rows.first?.isRecord == true)
    }

    @Test("the scale spans at least 12% of the value, so a small swing stays small")
    func scale() {
        let range = LiftLog.scale([400, 402])
        #expect(range.upperBound - range.lowerBound >= 401 * LiftLog.minimumSpan)
        #expect(LiftLog.ticks(380...440) == [400, 420, 440] || LiftLog.ticks(380...440) == [380, 400, 420, 440])
    }
}
