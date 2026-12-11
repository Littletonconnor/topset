import Contracts
import Testing

@testable import Store

@Suite("Plan keys")
struct PlanKeysTests {
    @Test("day keys are slugs of the name, made unique")
    func dayKeys() {
        #expect(PlanKeys.slug("Push A") == "push-a")
        #expect(PlanKeys.slug("  Upper / Lower  ") == "upper-lower")
        #expect(PlanKeys.slug("Día de piernas") == "dia-de-piernas")
        #expect(PlanKeys.slug("!!!") == "day")
        #expect(PlanKeys.freeDayKey("Push A", taken: ["push-a"]) == "push-a-2")
    }

    @Test("a removed slot's number is never reused")
    func slotKeys() {
        #expect(PlanKeys.nextSlotKey(dayKey: "push-a", taken: ["push-a.1", "push-a.3", "pull-a.7"]) == "push-a.4")
        #expect(PlanKeys.nextSlotKey(dayKey: "legs", taken: []) == "legs.1")
    }

    @Test("a spec's missing keys are filled")
    func assigns() {
        let day = ProgramDay(
            dayKey: "", name: "Push A", weekday: .wed,
            prescriptions: [
                Prescription(slotKey: "", exerciseID: "barbell-bench-press", sets: 3, reps: nil, target: .rpe),
                Prescription(slotKey: "", exerciseID: "cable-fly", sets: 3, reps: nil, target: .rpe),
            ])
        let keyed = PlanKeys.assigningKeys([day])
        #expect(keyed.first?.dayKey == "push-a")
        #expect(keyed.first?.prescriptions.map(\.slotKey) == ["push-a.1", "push-a.2"])
    }
}
