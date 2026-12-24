import Contracts
import Foundation
import SwiftData
import Training

extension BlockCheckIn {
    /// The changes from the block review, named for the lifter, and how long the next run is.
    init(_ next: NextBlock, program: Program, plan: ProgramSpec, endsOn: Date, startsOn: Date) {
        let changes = next.changes.map { change in
            Change(
                id: change.id, kind: Self.kind(change.kind, plan: plan), reason: change.reason,
                edits: change.edits.map(Self.op))
        }
        self.init(
            programID: program.id, programName: program.name, weeks: next.weeks, isTest: next.purpose == .test,
            endsOn: endsOn, startsOn: startsOn, changes: changes)
        weekEdits = Self.weekEdits(next.weeks, plan: plan)
    }

    private static func kind(_ kind: NextBlock.Change.Kind, plan: ProgramSpec) -> Change.Kind {
        switch kind {
        case .sets(let group, let from, let to):
            return .sets(group: PlanReview.name(group), from: Int(from.rounded()), to: Int(to.rounded()))
        case .reps(let slotKey, let from, let to):
            let name = plan.prescription(slotKey).map { Catalog.name($0.exerciseID) } ?? slotKey
            return .reps(exercise: name, from: from.map(wire), to: wire(to))
        case .swap(_, let fromID, let toID, _):
            return .swap(from: Catalog.name(fromID), to: toID.map(Catalog.name))
        }
    }

    /// A review edit as the program's own edit; a field the review leaves out stays as it was.
    static func op(_ edit: NextBlock.Edit) -> ChangeOp {
        switch edit {
        case .swapExercise(let slotKey, let exerciseID):
            return .swapExercise(slotKey: slotKey, exerciseID: exerciseID, with: nil)
        case .updatePrescription(let slotKey, let sets, let reps, let rpe):
            var patch = PrescriptionPatch(sets: sets)
            if let reps { patch.reps = .some(wire(reps)) }
            if let rpe { patch.rpe = .some(wire(rpe)) }
            return .updatePrescription(slotKey: slotKey, set: patch)
        }
    }

    /// The next block's length, when it differs: a one-week test has no deload, a block after one gets its own back.
    private static func weekEdits(_ weeks: Int, plan: ProgramSpec) -> [ChangeOp] {
        guard weeks != plan.weeks else { return [] }
        let deload = weeks >= BlockReviewer.checkInWeeks ? PlanDeload(weeks: [weeks]) : nil
        return [.setWeeks(weeks), .setDeload(deload)]
    }

    private static func wire(_ bounds: Bounds) -> WireRange {
        WireRange(min: bounds.min, max: bounds.max)
    }
}
