import Testing
import Training

@testable import WatchSync

@Suite("Turning the Crown")
struct SetDialTests {
    private let set = SetInput(type: .working, loadLb: 225, reps: 5, rpe: nil)

    private func dial(_ type: LoadingType, _ unit: WeightUnit = .pounds) -> SetDial {
        SetDial(gym: unit.standardGym, unit: unit, loadingType: type)
    }

    @Test("each click is the next weight the gym can load")
    func loads() {
        #expect(dial(.barbell).turn(set, .load(.plain), by: 2).loadLb == 235)
        #expect(dial(.barbell).turn(set, .load(.plain), by: -1).loadLb == 220)
        #expect(dial(.barbell).turn(set, .load(.plain), by: -100).loadLb == 45)
        #expect(dial(.barbell, .kilograms).turn(set, .load(.plain), by: 0).loadLb == 225)
        let blank = SetInput(type: .working, loadLb: nil, reps: 5, rpe: nil)
        #expect(dial(.dumbbell).turn(blank, .load(.plain), by: 1).loadLb == 5)
    }

    @Test("reps, time and distance step and stop above zero")
    func others() {
        #expect(dial(.barbell).turn(set, .reps, by: 3).reps == 8)
        #expect(dial(.barbell).turn(set, .reps, by: -9).reps == 1)
        #expect(dial(.time).turn(set, .time, by: 6).durationS == 30)
        let far = dial(.dumbbell, .kilograms).turn(set, .distance(.short), by: 8)
        #expect(far.distanceM == 40)
    }
}
