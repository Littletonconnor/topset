import Activities
import Testing

@testable import Widgets

struct LiftProviderTests {
    private let snapshot: WidgetSnapshot = {
        var snapshot = WidgetSnapshot.empty
        snapshot.lifts = [
            .init(
                id: "back-squat", name: "Back Squat", shortName: "Squat", e1rmLb: 315, changeLb: 20, history: []
            ),
            .init(
                id: "barbell-bench-press", name: "Bench Press", shortName: "Bench", e1rmLb: 245, changeLb: nil,
                history: []),
        ]
        return snapshot
    }()

    @Test func followsTheChosenLift() {
        #expect(LiftProvider.lift("barbell-bench-press", in: snapshot)?.name == "Bench Press")
    }

    @Test func fallsBackToTheMostTrainedLift() {
        #expect(LiftProvider.lift(nil, in: snapshot)?.id == "back-squat")
        #expect(LiftProvider.lift("deadlift", in: snapshot)?.id == "back-squat")
        #expect(LiftProvider.lift(nil, in: .empty) == nil)
    }
}
