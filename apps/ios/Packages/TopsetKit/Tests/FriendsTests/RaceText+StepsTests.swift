import Contracts
import Testing
import Training

@testable import Friends

@MainActor
@Suite("How each challenge goes")
struct RaceTextStepsTests {
    @Test("every kind has three steps and a few words, with one friend or several", arguments: Race.Kind.allCases)
    func steps(kind: Race.Kind) {
        for isGroup in [false, true] {
            let steps = RaceText.steps(kind, aim: .usual(kind), isGroup: isGroup)
            #expect(steps.count == 3 && Set(steps).count == 3 && steps.allSatisfy { $0.hasSuffix(".") })
        }
        #expect(!RaceText.hint(kind).isEmpty && !RaceText.name(kind).isEmpty && !RaceText.rule(kind).isEmpty)
    }

    @Test("the last step is how it is won, with what it is to")
    func last() {
        #expect(RaceText.steps(.pushUps, aim: RaceAim(target: 250), isGroup: false).last == "First to 250 wins.")
        let bench = RaceText.steps(.mostReps, aim: .usual(.mostReps, unit: .pounds), isGroup: false)
        #expect(bench.first?.hasSuffix("for Barbell Bench Press and have a spotter.") == true)
        #expect(RaceText.steps(.deck, aim: .usual(.deck), isGroup: false)[1] == "You both get the same deck.")
        #expect(
            RaceText.steps(.lift, aim: RaceAim(exerciseID: "deadlift"), isGroup: true).first
                == "Do Deadlift in your workouts.")
    }

    @Test("under the faces, who is in it")
    func between() {
        #expect(RaceText.whoIsIn(["Maya"], of: 1) == "1 v 1 with Maya")
        #expect(RaceText.whoIsIn(["Maya"], of: 4) == "1 v 1 with Maya. Tap more for a group.")
        #expect(RaceText.whoIsIn(["Maya", "Riley", "Jo"], of: 4) == "Group of 4")
        #expect(RaceText.whoIsIn([], of: 1) == "Pick a friend")
        #expect(RaceText.whoIsIn([], of: 4) == "Pick one friend or more")
        #expect(RaceText.between(["Maya"]) == "1 v 1 with Maya")
        #expect(RaceText.between(["Maya", "Jo"]) == "Group · You, Maya, and Jo")
        #expect(RaceText.between(["Maya", "Jo", "Riley", "Theo"]) == "Group · You and 4 friends")
    }

    @Test("only what a kind is played to is sent")
    func spec() {
        let dates = ChallengeDates()
        let pushUps = ChallengeSpecRecord(.pushUps, aim: .usual(.pushUps), friends: ["maya"], dates: dates)
        #expect(pushUps.target == 100 && pushUps.goalM == nil && pushUps.loadLb == nil && pushUps.exerciseID == nil)
        #expect(pushUps.kind == .pushUps && pushUps.friendIDs == ["maya"] && pushUps.endsOn == dates.endsOn)
        let aim = RaceAim.usual(.mostReps, unit: .pounds)
        let reps = ChallengeSpecRecord(.mostReps, aim: aim, friends: ["maya"], dates: dates)
        #expect(reps.exerciseID == "barbell-bench-press" && reps.loadLb == 135 && reps.target == nil)
    }
}
