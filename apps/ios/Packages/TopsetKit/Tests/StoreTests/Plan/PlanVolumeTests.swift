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

    @Test("each group's band is the one the lifter's AI reads in the training summary")
    func ranges() {
        #expect(PlanVolume.range(for: .chest) == 10...20)
        #expect(PlanVolume.range(for: .hamstrings) == 10...20)
        for group in MuscleGroup.allCases {
            let bounds = PeriodVolume.groupTargets[group]
            #expect(PlanVolume.range(for: group) == bounds.map { $0.min...$0.max })
        }
        #expect(PlanVolume.span == "0 to 52")
    }
}
