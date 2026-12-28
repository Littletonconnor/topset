import Contracts
import DesignSystem
import Foundation
import Store
import Testing
import Training

@testable import Friends

@Suite("A workout or PR as a link")
struct ShareMomentLinkTests {
    private func best(_ id: String, _ name: String, _ load: Double) -> ShareMoment {
        .best(
            SharedBest(
                exerciseID: id, name: name, set: SetInput(type: .working, loadLb: load, reps: 6, rpe: 9),
                unit: .pounds))
    }

    @Test("a barbell PR shows its plates, until weights are hidden: then no plate can say the weight")
    func plates() {
        let squat = best("back-squat", "Back Squat", 255)
        let gym = WeightUnit.pounds.standardGym
        guard case .bar(let figure, let lift, let plates) = squat.linkScene(weights: true, gym: gym) else {
            Issue.record("not on a bar")
            return
        }
        #expect(figure == "255 lb × 6")
        #expect(lift == "Back Squat PR")
        #expect(plates == [45, 35, 25].map { WeightPlate($0, metric: false) }, "as the summary loads it")
        #expect(
            squat.linkScene(weights: false, gym: gym)
                == .lift(exerciseID: "back-squat", title: "Back Squat", detail: "New PR"))
    }

    @Test("a workout shows its first lifts and how many sets each")
    func workout() {
        let lines = (1...8).map {
            SharedWorkout.Line(
                exerciseID: "lift-\($0)", name: "Lift", set: "", figure: "", figureWithoutWeights: "", sets: $0)
        }
        let moment = ShareMoment.workout(
            SharedWorkout(name: "Lower", day: "", detail: "", lines: lines, tally: "36 sets"))
        #expect(
            moment.linkScene(weights: true, gym: nil)
                == .workout(
                    name: "Lower", tally: "36 sets",
                    lifts: (1...WorkoutFloor.most).map { .init("lift-\($0)", sets: $0) }))
        #expect(moment.linkTitle(from: "Connor") == "Connor finished Lower")
    }

    @Test("its title says whose PR it is", arguments: [("Back Squat", "a"), ("Overhead Press", "an")])
    func title(lift: String, article: String) {
        #expect(best("x", lift, 100).linkTitle(from: "Connor") == "Connor hit \(article) \(lift) PR")
    }
}
