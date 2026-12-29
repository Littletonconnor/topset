import Contracts
import Foundation
import Testing
import Training

@testable import Store

@Suite("The top of the week's answer")
struct CoachSkyTests {
    private func sky(_ kind: CoachAnswer.Kind, _ fill: (inout CoachAnswer) -> Void = { _ in }) -> CoachSky {
        var answer = CoachAnswer(kind: kind, key: kind.rawValue)
        answer.exerciseId = "barbell-bench-press"
        answer.group = .chest
        answer.set = GoalSet(loadLb: 195, reps: 6)
        fill(&answer)
        return CoachSky(CoachAdvice(answer, fix: CoachFix(.addSets(4))), proof: nil)
    }

    @Test("too few sets: a plate for each one now, and one for each more to grow")
    func sets() {
        let sky = sky(.moreSets) { $0.from = 6 }
        #expect(sky.eyebrow == "Barbell Bench Press is stuck at 195 × 6")
        #expect(sky.picture == .sets(done: 6, toGo: 4))
        #expect(sky.ground == .pair("6 sets a week now", "4 more to grow"))
        #expect(self.sky(.moreSets) { $0.from = 14 }.ground == .pair("14 sets a week now", "Room for 6 more"))
    }

    @Test("stopping early: the reps done, and the ones left")
    func early() {
        let sky = sky(.stoppingEarly) { $0.from = 4 }
        #expect(sky.eyebrow == "Most of your chest sets")
        #expect(sky.picture == .sets(done: 6, toGo: 4))
        #expect(sky.ground == .pair("6 reps done", "4 more in you"))
    }

    @Test("an answer with nothing to count shows its lift and says why")
    func why() {
        #expect(sky(.newLift).picture == .lifter("barbell-bench-press"))
        guard case .words(let words)? = sky(.limit, { $0.area = "Left shoulder" }).ground else {
            Issue.record("no reason")
            return
        }
        #expect(words.contains("Left shoulder"))
        #expect(sky(.tired) { ($0.exerciseId, $0.set) = (nil, nil) }.picture == .land)
    }

    @Test("sleep without its nights still says how short it is")
    func sleep() {
        let sky = sky(.shortSleep) { $0.from = 340 }
        #expect(sky.eyebrow == "Barbell Bench Press is stuck at 195 × 6")
        #expect(sky.detail == "You’ve slept under 6 hours a night for 2 weeks")
        #expect(sky.ground == nil)
    }
}
