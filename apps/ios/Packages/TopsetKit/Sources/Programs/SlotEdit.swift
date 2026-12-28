import Contracts
import Foundation

/// A change to one lift of a program day, before the lifter says how long it
/// lasts. The sheet opens on what this week asks for, and each answer takes
/// only what was changed, so a lighter week's numbers never reach the plan.
struct SlotEdit: Equatable {
    /// The lift as this week's workout opens it.
    struct Week: Equatable {
        let shown: Prescription
        /// False for a lift that is only here this week: swapped in, from
        /// another day, or a max day's.
        var isInProgram = true
    }

    /// The lift as the program has it.
    let planned: Prescription
    /// Nil when only the program can change.
    let week: Week?
    var draft: Prescription
    /// This week's weight, once a new one is typed.
    var weekLb: Double?

    init(_ planned: Prescription, week: Week? = nil) {
        // Sets with weights of their own are the program's: one weight for the week says too little.
        let week = planned.isSetBySet && week?.isInProgram == true ? nil : week
        self.planned = planned
        self.week = week
        draft = Self.opening(planned, week: week)
    }

    /// What the sheet opens on: the plan, with this week's sets and effort.
    private static func opening(_ planned: Prescription, week: Week?) -> Prescription {
        guard let week else { return planned }
        var start = planned
        start.sets = week.shown.sets
        start.rpe = week.shown.rpe
        return start
    }

    private var start: Prescription { Self.opening(planned, week: week) }

    /// Only sets and weight can change for one week, so a lift that is only here this week shows nothing else.
    var isWeekOnly: Bool { week?.isInProgram == false }

    var isChanged: Bool { draft != start || newWeekLb != nil }

    /// The weight this week opens with. Nil with none yet, when it is help
    /// taken off, or once the plan's own weight changes here.
    var weekStartLb: Double? {
        guard let week, draft.target == planned.target else { return nil }
        if case .assisted = planned.target { return nil }
        return week.shown.target.loadLb.flatMap { $0 > 0 ? $0 : nil }
    }

    /// The new weight, if one was typed over this week's.
    private var newWeekLb: Double? {
        guard let weekStartLb, let weekLb, weekLb > 0, weekLb != weekStartLb else { return nil }
        return weekLb
    }

    /// The new weight as this week's change: typed over this week's, or the plan's own new one.
    private var weightChange: [AdjustOp] {
        guard week != nil else { return [] }
        if let newWeekLb { return [.setLoad(slotKey: planned.slotKey, loadLb: newWeekLb)] }
        guard draft.target != planned.target, case .load(let lb) = draft.target, lb > 0 else { return [] }
        return [.setLoad(slotKey: planned.slotKey, loadLb: lb)]
    }

    /// The change for this week's workout alone. Nil when it needs the
    /// program, as new reps, rest or effort do.
    var thisWeek: [AdjustOp]? {
        guard let week else { return nil }
        var rest = draft
        rest.sets = start.sets
        if !weightChange.isEmpty { rest.target = planned.target }
        let changes = Self.setChanges(draft.sets - week.shown.sets, slotKey: planned.slotKey) + weightChange
        return rest == start && !changes.isEmpty ? changes : nil
    }

    /// The change to the program from now on; nil when none of it reaches the plan.
    var fromNowOn: Prescription? {
        guard !isWeekOnly else { return nil }
        var next = draft
        if draft.sets == start.sets, !draft.isSetBySet { next.sets = planned.sets }
        if draft.rpe == start.rpe { next.rpe = planned.rpe }
        if let newWeekLb, case .load = planned.target { next.target = .load(lb: newWeekLb) }
        return next == planned ? nil : next
    }

    /// What goes with a change from now on, so this week's workout has the
    /// numbers typed: a lift the lifter has done opens at its next weight, not
    /// the plan's, and carries on from what they lift.
    var withFromNowOn: [AdjustOp] {
        guard let week else { return [] }
        let sets = draft.sets == start.sets ? 0 : planned.sets - week.shown.sets
        return Self.setChanges(sets, slotKey: planned.slotKey) + weightChange
    }

    /// One change takes at most 3 sets away or adds 2, so a bigger one is several.
    private static func setChanges(_ delta: Int, slotKey: String) -> [AdjustOp] {
        var left = delta
        var changes: [AdjustOp] = []
        while left != 0 {
            let step = min(2, max(-3, left))
            changes.append(.changeSets(slotKey: slotKey, delta: step))
            left -= step
        }
        return changes
    }
}
