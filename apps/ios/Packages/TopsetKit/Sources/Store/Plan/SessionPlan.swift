import Contracts
import Foundation

/// A planned day with that week's overrides applied: what a session starts
/// from. Overrides apply in the order they were made; a skip removes the slot.
public struct SessionPlan: Hashable, Sendable {
    /// One exercise as the session will run it this week.
    public struct Slot: Hashable, Sendable {
        public var prescription: Prescription
        /// A load the week names outright, which wins over progression.
        public var loadLb: Double?
        /// Percent change to the load the session would otherwise pick: −10 is 10% lighter.
        public var loadPct: Int

        /// The working load for the session, from the one it would otherwise use.
        public func load(from base: Double?) -> Double? {
            if let loadLb { return loadLb }
            guard let base, loadPct != 0 else { return base }
            return base * Double(100 + loadPct) / 100
        }
    }

    public var slots: [Slot]

    public init(day: ProgramDay, changes: [AdjustOp]) {
        var slots = day.prescriptions.map { Slot(prescription: $0, loadLb: nil, loadPct: 0) }
        for change in changes {
            Self.apply(change, to: &slots)
        }
        self.slots = slots
    }

    private static func apply(_ change: AdjustOp, to slots: inout [Slot]) {
        if case .skipExercise(let slotKey) = change {
            slots.removeAll { $0.prescription.slotKey == slotKey }
            return
        }
        for index in slots.indices where change.slotKey.map({ $0 == slots[index].prescription.slotKey }) ?? true {
            apply(change, to: &slots[index])
        }
    }

    private static func apply(_ change: AdjustOp, to slot: inout Slot) {
        switch change {
        case .scaleLoad(_, let pct):
            slot.loadPct += pct
        case .changeSets(_, let delta):
            slot.prescription.sets = max(1, slot.prescription.sets + delta)
        case .setLoad(_, let loadLb):
            slot.loadLb = loadLb
            slot.loadPct = 0
        case .swapExercise(_, let exerciseID):
            slot.prescription.exerciseID = exerciseID
        case .skipExercise:
            break
        }
    }
}
