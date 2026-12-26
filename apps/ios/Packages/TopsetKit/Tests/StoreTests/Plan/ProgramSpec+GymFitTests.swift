import Contracts
import Foundation
import Testing
import Training

@testable import Store

@MainActor
@Suite("A friend's program in the lifter's gym")
struct ProgramSpecGymFitTests {
    private let plan = DemoSeed.claudeProgram

    private func swaps(_ input: ReadyProgram.Input) -> [ProgramSpec.FitSwap] {
        var keyed = plan
        keyed.days = PlanKeys.assigningKeys(plan.days)
        return keyed.swaps(toFit: input)
    }

    @Test("a full gym changes nothing")
    func fullGym() {
        #expect(swaps(ReadyProgram.Input(experience: .intermediate, weekdays: [])).isEmpty)
    }

    @Test("with dumbbells and a bench, each lift that needs more becomes one that doesn't, never twice in a day")
    func dumbbells() {
        let kit = GymGear.full(["dumbbell", "bench"], items: EquipmentList.items)
        let input = ReadyProgram.Input(experience: .intermediate, weekdays: [], kit: kit)
        let found = swaps(input)
        #expect(!found.isEmpty)
        #expect(found.allSatisfy { input.canDo($0.exercise.id) })
        var days = PlanKeys.assigningKeys(plan.days)
        let byKey = Dictionary(found.map { ($0.slotKey, $0.exercise.id) }, uniquingKeysWith: { first, _ in first })
        for day in days.indices {
            for slot in days[day].prescriptions.indices {
                let key = days[day].prescriptions[slot].slotKey
                if let swap = byKey[key] { days[day].prescriptions[slot].exerciseID = swap }
            }
            let ids = days[day].prescriptions.map(\.exerciseID)
            #expect(Set(ids).count == ids.count)
        }
    }
}
