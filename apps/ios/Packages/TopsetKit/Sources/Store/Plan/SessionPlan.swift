import Contracts
import Foundation

/// A planned day with that week's overrides applied: what a session starts
/// from. Overrides apply in the order they were made; a skip removes the slot,
/// and a rest day removes them all. A moved day keeps its slots.
public struct SessionPlan: Hashable, Sendable {
    /// One exercise as the session will run it this week.
    public struct Slot: Hashable, Sendable {
        public var prescription: Prescription
        /// A load the week names outright, which wins over progression.
        public var loadLb: Double?
        /// Percent change to the load the session would otherwise pick: −10 is 10% lighter.
        public var loadPct: Int
        /// The day a missed workout's lift was planned on, for a lift that joined this one.
        public var from: ProgramDay.Source?
        /// The sets after one heavy rep, on the way to a max day; nil when every set is the same.
        public var lighter: Lighter?

        /// Sets lighter than the first, as a percent of the lifter's max.
        public struct Lighter: Hashable, Sendable {
            public var pct: Double
            public var reps: Int
        }

        /// The working load for the session, from the one it would otherwise use.
        public func load(from base: Double?) -> Double? {
            if let loadLb { return loadLb }
            guard let base, loadPct != 0 else { return base }
            return base * Double(100 + loadPct) / 100
        }
    }

    public var slots: [Slot]
    /// A lighter session than the plan: the program's deload week, or a whole
    /// day scaled lighter for the week. Progression skips it.
    public var deload: Bool
    /// Two sets of each lift, coming back after time away.
    public private(set) var isEasy = false

    /// - Parameters:
    ///   - percentsWritten: what the deload's changes take off every load, given back to a percent of a max
    ///     whose own lighter week is written in; 0 when they take it all.
    ///   - days: the program's days, which a lift from another day is read from.
    public init(
        day: ProgramDay, changes: [AdjustOp], deload: Bool = false, percentsWritten: Int = 0, days: [ProgramDay] = []
    ) {
        var slots = day.prescriptions.map { Slot(prescription: $0, loadLb: nil, loadPct: 0) }
        for change in changes {
            if case .addFromDay(let dayKey, let slotKey, let sets) = change {
                Self.add(slotKey, sets: sets, from: days.first { $0.dayKey == dayKey }, to: &slots)
            }
            Self.apply(change, to: &slots)
        }
        for index in slots.indices where slots[index].prescription.target.percent != nil {
            slots[index].loadPct -= percentsWritten
        }
        let lighter = deload || changes.contains { Self.lighterDay($0) }
        if lighter {
            for index in slots.indices { slots[index].prescription = slots[index].prescription.eased }
        }
        self.slots = slots
        self.deload = lighter
    }

    /// Leaves each lift its first two sets.
    mutating func ease() {
        for index in slots.indices {
            slots[index].prescription.sets = min(slots[index].prescription.sets, ProgramCalendar.easySets)
        }
        isEasy = true
    }

    /// The changes a deload week makes to every slot: its load percent and
    /// its sets, never below one.
    public static func deloadChanges(_ deload: PlanDeload) -> [AdjustOp] {
        var changes: [AdjustOp] = []
        if deload.loadPct != 0 { changes.append(.scaleLoad(slotKey: nil, pct: deload.loadPct)) }
        if deload.setsDelta != 0 { changes.append(.changeSets(slotKey: nil, delta: deload.setsDelta)) }
        return changes
    }

    /// The whole day lighter: an early deload, or an off day the lifter or their AI made lighter.
    private static func lighterDay(_ change: AdjustOp) -> Bool {
        if case .scaleLoad(nil, let pct) = change { return pct < 0 }
        return false
    }

    /// A lift from a missed day goes in after the day's first two, ahead of its smaller lifts.
    private static func add(_ slotKey: String, sets: Int, from day: ProgramDay?, to slots: inout [Slot]) {
        guard let day, var lift = day.prescriptions.first(where: { $0.slotKey == slotKey }),
            !slots.contains(where: { $0.prescription.slotKey == slotKey })
        else { return }
        lift.sets = sets
        lift.superset = nil
        var index = slots.lastIndex { $0.from != nil }.map { $0 + 1 } ?? min(leadingLifts, slots.count)
        // Never between two lifts done as a superset.
        while index > 0, index < slots.count, let pair = slots[index].prescription.superset,
            slots[index - 1].prescription.superset == pair
        {
            index += 1
        }
        slots.insert(
            Slot(prescription: lift, loadLb: nil, loadPct: 0, from: .init(dayKey: day.dayKey, weekday: day.weekday)),
            at: index)
    }

    /// The lifts a day keeps ahead of any that join it.
    static let leadingLifts = 2

    private static func apply(_ change: AdjustOp, to slots: inout [Slot]) {
        switch change {
        case .skipExercise(let slotKey):
            slots.removeAll { $0.prescription.slotKey == slotKey }
            return
        case .skipDay:
            slots.removeAll()
            return
        case .moveDay, .addFromDay:
            return
        default:
            break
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
            slot.prescription.bySet = []
            // The planned weight belongs to the planned lift: the new one opens
            // at its own next load, else at the weight that lands the effort.
            switch slot.prescription.target {
            case .load: slot.prescription.target = .rpe
            case .percentOfE1RM:
                slot.prescription.target = .rpe
                slot.prescription.amrapLast = false
            case .rpe, .bodyweight, .time, .distance, .assisted: break
            }
        case .skipExercise, .skipDay, .moveDay, .addFromDay:
            break
        }
    }
}

extension ProgramDay {
    /// The day a lift came from, when it joined another day's workout.
    public struct Source: Hashable, Sendable {
        public let dayKey: String
        public let weekday: Weekday?

        public init(dayKey: String, weekday: Weekday?) {
            self.dayKey = dayKey
            self.weekday = weekday
        }
    }
}

extension Prescription {
    /// The hardest a set in a lighter session goes: 4 or more reps left.
    static let easedRPE = 6.0

    /// The slot as a lighter session runs it: the effort comes down with the
    /// load, so the target never asks for more than RPE 6.
    public var eased: Prescription {
        guard rpe != nil || reps != nil else { return self }
        var eased = self
        eased.rpe = WireRange(
            min: min(rpe?.min ?? Self.easedRPE, Self.easedRPE), max: min(rpe?.max ?? Self.easedRPE, Self.easedRPE))
        return eased
    }
}
