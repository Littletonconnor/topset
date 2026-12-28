import Contracts
import Foundation
import Testing
import Training

@testable import Store

@MainActor
@Suite("A week's question in words")
struct WeekChangeTextTests {
    private func offer(week: Int?, underWay: Bool = false) -> EarlyDeload {
        var offer = EarlyDeload(
            exerciseIDs: ["back-squat", "barbell-bench-press"], names: ["Back Squat", "Barbell Bench Press"],
            programID: week == nil ? nil : "prg_1", week: week, lighterLb: 225)
        offer.isUnderWay = underWay
        return offer
    }

    @Test("a lighter week names the lifts, the weight and when")
    func lighter() {
        let card = WeekChangeText.card(.lighter(offer(week: 4)))
        #expect(card.title == "Take next week lighter")
        #expect(card.detail == "Back Squat and Barbell Bench Press are stuck")
        #expect(card.change == "Back Squat at about \(loadLabel(225))")
        #expect(card.changeDetail == "Up to 3 fewer sets a lift")
        #expect(card.yes == "Make it lighter" && card.other == "Not now")
        #expect(WeekChangeText.today(.lighter(offer(week: 4))) == "Next week could go lighter")
        #expect(WeekChangeText.card(.lighter(offer(week: 4, underWay: true))).title == "Take this week lighter")
        #expect(WeekChangeText.today(.lighter(offer(week: nil))) == "A lighter week would help")
    }

    @Test("new maxes say what earned them, and one coming down says why")
    func maxes() {
        let lift = { (id: String, reps: Int) in
            let session = MaxStep.Session(
                week: 3, maxLb: 315, loadLb: 265, reps: 3,
                sets: [SetInput(type: .working, loadLb: 265, reps: reps, rpe: 9)])
            return MaxSteps.Lift(
                id: id,
                step: MaxStep(
                    maxLb: 315, size: MaxStep.Size(up: 10, round: 5), sessions: [session],
                    heaviest: 3, before: []))
        }
        let steps = MaxSteps(programID: "prg_1", after: 4, from: 5, weeks: 4, lifts: [lift("back-squat", 5)])
        let card = WeekChangeText.card(.maxes(steps))
        #expect(card.title == "Your squat max is up to 325")
        #expect(card.detail == "You did 265 × 5 and only needed 3 reps")
        #expect(card.change == "1 lift goes up" && card.changeDetail == "For the next 4 weeks")
        #expect(card.yes == "Use these" && card.other == "See why")
    }

    @Test("body weight is offered to be picked, and read once its goal is over")
    func weight() {
        let offer = WeekChangeText.card(.weight(.offer))
        #expect(offer.title == "What should your weight do?")
        #expect(offer.yes == "Pick one" && offer.other == "Not now")
        let goal = WeightGoal(.hold, startLb: 180, advanced: false, at: .now.addingTimeInterval(-90 * 86_400))
        let done = WeekChangeText.card(.weight(.done(WeightTrailRead(goal, days: []))))
        #expect(done.title == "You held your weight")
        #expect(done.detail == "12 weeks done. Pick what’s next")
    }
}
