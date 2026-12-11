import Contracts
import Testing
import Training

@testable import Store

@Suite("Plan volume")
struct PlanVolumeTests {
    @Test("primary muscles count whole sets, secondary half, per group")
    func weekly() {
        let lookup: (String) -> ExerciseInput? = { id in
            switch id {
            case "barbell-bench-press":
                ExerciseInput(
                    id: id, primaryMuscles: ["chest"], secondaryMuscles: ["triceps", "front_delts"],
                    loadingType: .barbell, laterality: .bilateral, tracking: .weightReps)
            case "back-squat":
                ExerciseInput(
                    id: id, primaryMuscles: ["quads"], secondaryMuscles: ["glutes"], loadingType: .barbell,
                    laterality: .bilateral, tracking: .weightReps)
            default: nil
            }
        }
        let rows = PlanVolume.weekly(PlanFixtures.plan.days, exercise: lookup)
        #expect(rows.map(\.group) == [.chest, .shoulders, .quads, .glutes, .arms])
        #expect(rows.first { $0.group == .chest }?.sets == 3)
        #expect(rows.first { $0.group == .arms }?.sets == 1.5)
    }
}
