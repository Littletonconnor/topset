import DesignSystem
import Foundation
import Store
import Testing
import Training

@testable import Home

@MainActor
@Suite("Goal card")
struct GoalWidgetTests {
    private func lift(_ name: String, now: Double?, target: Double, reps: Int? = nil, reached: Bool = false)
        -> GoalProgress
    {
        GoalProgress(
            source: .program, name: name, currentLb: now, targetLb: target, reached: reached, exerciseID: "deadlift",
            reps: reps)
    }

    private func weight(_ now: Double?, target: Double) -> GoalProgress {
        GoalProgress(source: .weight, name: "Body weight", currentLb: now, targetLb: target, reached: false)
    }

    @Test("names its target in the lifter's unit and says what to log before there is a number")
    func names() {
        let set = lift("Deadlift", now: nil, target: 315, reps: 5)
        #expect(GoalWidget.title(set) == "Deadlift \(loadLabel(315, whole: true)) × 5")
        #expect(GoalWidget.verdict(set) == .neutral("Log a heavy set to see how far"))
        #expect(GoalWidget.verdict(weight(nil, target: 185)) == .neutral("Weigh in to see how far"))
        let reached = lift("Squat", now: 320, target: 315, reached: true)
        #expect(GoalWidget.verdict(reached) == .up("Reached"))
        #expect(GoalWidget.label(reached) == "Goal reached" && GoalWidget.detail(reached) == "Squat")
    }

    @Test("says how far it has come since it was set, and a body weight counts down as well as up")
    func change() {
        let set = Date(timeIntervalSince1970: 1_790_000_000)
        func point(_ days: Double, _ pounds: Double) -> GoalProgress.Point {
            .init(date: set.addingTimeInterval(days * 86_400), pounds: pounds)
        }
        // From where the lift stood when the goal was set, not from the oldest number.
        let line = [point(-20, 400), point(-2, 430), point(10, 440), point(30, 455)]
        #expect(GoalProgress.change(line, since: set) == .init(pounds: 25, since: line[1].date))
        #expect(GoalProgress.change([point(3, 430)], since: set) == nil)
        var cut = weight(190, target: 180)
        #expect(GoalWidget.verdict(cut) == .neutral("\(loadLabel(10, whole: true)) to go"))
        cut.change = .init(pounds: -5, since: set)
        #expect(GoalWidget.detail(cut)?.hasPrefix("Down \(loadLabel(5, whole: true)) since") == true)
    }

    @Test("a weight held where it should be shows the target, never 0 to go")
    func held() {
        let unit = WeightUnit.current.symbol
        #expect(GoalWidget.figures(weight(180.2, target: 180)) == [.init(loadText(180, whole: true), unit)])
    }

    @Test("a tap opens where the goal is set")
    func routes() {
        #expect(GoalWidget.route(lift("Deadlift", now: 300, target: 315, reps: 5)) == .goals)
        #expect(GoalWidget.route(weight(190, target: 180)) == .body)
        let own = GoalProgress(
            source: .own, name: "Deadlift", currentLb: 300, targetLb: 315, reached: false, exerciseID: "deadlift")
        #expect(GoalWidget.route(own) == .exercise(id: "deadlift"))
    }
}
