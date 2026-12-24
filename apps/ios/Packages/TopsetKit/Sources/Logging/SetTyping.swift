import Foundation
import Store
import Training

/// The set the keypad is typing into. Its row shows `entry` in place of the
/// set's numbers, the focused one ringed; the keypad under the page sends its
/// keys here. ⌃ and ⌄ walk the set's numbers in table order, then RPE when
/// the set takes one.
struct SetTyping {
    let set: WorkoutSet
    var entry: SetEntry
    /// The set takes an RPE: a working set, as Settings › Training asks.
    let asksRPE: Bool
    /// True when the set can't log without a weight: a bodyweight lift's added weight can stay blank.
    let needsWeight: Bool

    /// - Parameter lift: the set's lift, when the set is a copy that isn't in it.
    init(_ set: WorkoutSet, of lift: WorkoutExercise? = nil, field: SetEntry.Field, asksRPE: Bool) {
        let lift = lift ?? set.exercise
        let columns = lift?.columns ?? SetColumns(tracking: .weightReps, loadMode: .weight)
        let fields = columns.columns.map(SetEntry.Field.init)
        self.set = set
        self.asksRPE = asksRPE
        needsWeight = Self.needsWeight(lift)
        entry = SetEntry(
            set.input, columns: columns, field: Self.opening(field, fields: fields, asksRPE: asksRPE))
    }

    var field: SetEntry.Field { entry.field }

    /// The fields ⌃ and ⌄ walk, in order.
    var fields: [SetEntry.Field] {
        Self.order(entry.columns, asksRPE: asksRPE)
    }

    var previous: SetEntry.Field? {
        guard let index = fields.firstIndex(of: field), index > 0 else { return nil }
        return fields[index - 1]
    }

    var next: SetEntry.Field? { entry.next(asksRPE: asksRPE) }

    var canLog: Bool { entry.isComplete(needsWeight: needsWeight) }

    /// What Log or closing the keypad saves: the typed numbers the set
    /// records, and the set's own for the rest.
    var values: SetEntry.Values {
        let columns = entry.columns
        return SetEntry.Values(
            loadLb: columns.hasLoad ? entry.loadLb : set.loadLb,
            reps: columns.columns.contains(.reps) ? entry.repCount : nil,
            durationS: columns.hasTime ? entry.durationS : nil,
            distanceM: columns.hasDistance ? entry.distanceM : nil,
            rpe: asksRPE ? entry.rpe : set.rpe)
    }
}

extension SetTyping {
    static func order(_ columns: SetColumns, asksRPE: Bool) -> [SetEntry.Field] {
        columns.columns.map(SetEntry.Field.init) + (asksRPE ? [.rpe] : [])
    }

    /// The field the keypad opens on: the one tapped, when the set has it;
    /// RPE only when the set takes one (not on a warm-up). Otherwise the
    /// set's first number that isn't the weight: reps, time or distance.
    static func opening(_ field: SetEntry.Field, fields: [SetEntry.Field], asksRPE: Bool) -> SetEntry.Field {
        let measure = fields.last ?? .reps
        if field == .rpe { return asksRPE ? .rpe : measure }
        if fields.contains(field) { return field }
        return fields.first { $0 != .weight } ?? measure
    }

    /// True when a set of the lift can't log without a weight: a bodyweight
    /// lift's added weight can stay blank.
    static func needsWeight(_ lift: WorkoutExercise?) -> Bool {
        lift.map { $0.loadMode == .weight } ?? true
    }
}
