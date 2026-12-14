import Foundation
import Testing

@testable import Contracts

@Suite("Change ops")
struct ChangeOpTests {
    @Test("a patch leaves absent fields, sets present ones and clears nulls")
    func patchSemantics() throws {
        let json = #"{"sets": 4, "rpe": null}"#
        let patch = try WireFormat.decoder().decode(PrescriptionPatch.self, from: Data(json.utf8))
        let before = Prescription(
            slotKey: "push-a.1", exerciseID: "barbell-bench-press", sets: 3, reps: WireRange(min: 6, max: 8),
            target: .load(lb: 185), rpe: WireRange(min: 8, max: 8), restSeconds: 150)
        let after = patch.applied(to: before)
        #expect(after.sets == 4)
        #expect(after.rpe == nil)
        #expect(after.reps == before.reps)
        #expect(after.restSeconds == 150)
    }

    @Test("every op round-trips")
    func roundTrips() throws {
        let ops: [ChangeOp] = [
            .swapExercise(slotKey: "push-a.2", exerciseID: "landmine-press", with: PrescriptionPatch(sets: 3)),
            .updatePrescription(slotKey: "push-a.1", set: PrescriptionPatch(rpe: .some(nil))),
            .addExercise(
                dayKey: "push-a", afterSlotKey: nil,
                prescription: Prescription(
                    slotKey: "push-a.9", exerciseID: "lateral-raise", sets: 3, reps: WireRange(min: 12, max: 15),
                    target: .rpe)),
            .removeExercise(slotKey: "push-a.3"),
            .reorder(dayKey: "push-a", slotKeys: ["push-a.2", "push-a.1"]),
            .updateDay(dayKey: "push-a", name: "Push", weekday: .some(nil)),
            .removeDay(dayKey: "legs-a"),
            .setDeload(nil),
            .setWeeks(10),
            .setProgression(.fixed),
            .setSchedule(.anyDays),
        ]
        let data = try WireFormat.encoder().encode(ops)
        #expect(try WireFormat.decoder().decode([ChangeOp].self, from: data) == ops)
    }
}
