import Contracts
import Testing
import Training

@testable import Programs

@MainActor
@Suite("This week only: sets and weight")
struct WeekAdjustSheetTests {
    private let squat = Prescription(
        slotKey: "lower.1", exerciseID: "front-squat", sets: 3, reps: WireRange(min: 6, max: 8), target: .load(lb: 185))

    private func next(_ load: Double, _ way: Loads.SnapMode) -> Double {
        WeekAdjustSheet.Steps(planned: 185, step: 5, loadingType: .barbell, gym: WeightUnit.pounds.standardGym)
            .next(load, way)
    }

    @Test("the weight moves in the gym's own steps, from half the plan to a tenth over it")
    func steps() {
        #expect(next(185, .down) == 180)
        #expect(next(185, .up) == 190)
        #expect(next(95, .down) == 95)
        #expect(next(200, .up) == 200)
        let dumbbell = WeekAdjustSheet.Steps(
            planned: 20, step: 2, loadingType: .dumbbell, gym: WeightUnit.pounds.standardGym)
        #expect(dumbbell.next(20, .down) == 15)
        #expect(dumbbell.next(20, .up) == 25)
    }

    @Test("a weight saves as itself, and one put back saves nothing")
    func changes() {
        #expect(
            WeekAdjustSheet.changes(squat, setsDelta: -1, loadLb: 165)
                == [.changeSets(slotKey: "lower.1", delta: -1), .setLoad(slotKey: "lower.1", loadLb: 165)])
        #expect(WeekAdjustSheet.changes(squat, setsDelta: 0, loadLb: 185).isEmpty)
        #expect(WeekAdjustSheet.changes(squat, setsDelta: 0, loadLb: nil).isEmpty)
    }

    @Test("a lift picked by effort, or with help taken off, has no weight to move")
    func none() {
        var byEffort = squat
        byEffort.target = .rpe
        #expect(WeekAdjustSheet.startLb(byEffort) == nil)
        byEffort.target = .assisted(assistLb: 40)
        #expect(WeekAdjustSheet.startLb(byEffort) == nil)
        #expect(WeekAdjustSheet.startLb(squat) == 185)
    }
}
