import Foundation
import Training

/// What the lifter types on the set keypad: weight, reps, time or distance,
/// and RPE as text, and which of them the keys go to. The first key after a
/// field gains focus replaces its value, like a calculator, so typing 240
/// over a pre-filled 235 is three taps. Time fills m:ss from the right:
/// 1 3 0 is 1:30.
struct SetEntry: Equatable {
    enum Field: Equatable {
        case weight, reps, time, distance, rpe

        /// The field a table column types into.
        init(_ column: SetColumns.Column) {
            switch column {
            case .load: self = .weight
            case .reps: self = .reps
            case .time: self = .time
            case .distance: self = .distance
            }
        }
    }

    enum Key: Equatable {
        case digit(Int)
        case point
        case delete
    }

    /// What Log saves: the numbers as the set stores them.
    struct Values: Equatable {
        var loadLb: Double?
        var reps: Int?
        var durationS: Double?
        var distanceM: Double?
        var rpe: Double?
    }

    private(set) var weight: String
    private(set) var reps: String
    /// Time as typed digits, filling m:ss from the right.
    private(set) var timeDigits: String
    /// Distance in the shown unit (yd, m, mi or km), as typed.
    private(set) var distance: String
    /// RPE as typed; only a whole 6–10 counts, so "1" waits for the "0" of 10.
    private(set) var rpeText: String
    private(set) var field: Field
    /// True until the first key after focusing a field; that key replaces the value.
    private(set) var replaces = true
    /// The columns the set logs, for which fields it needs and how distance reads.
    let columns: SetColumns

    static let maxWeight = 2000.0
    static let maxReps = 100
    static let maxDistance = 100_000.0

    init(_ set: SetInput, columns: SetColumns, field: Field = .weight) {
        weight = set.loadLb.map { loadText($0) } ?? ""
        let seconds =
            columns.hasTime ? set.durationS ?? (columns.columns.contains(.reps) ? nil : set.reps.map(Double.init)) : nil
        reps = columns.columns.contains(.reps) ? set.reps.map(String.init) ?? "" : ""
        timeDigits = seconds.map(TimeDigits.digits) ?? ""
        distance = Self.distanceText(set.distanceM, columns: columns)
        rpeText = set.rpe.map { String(Int($0.rounded(.up))) } ?? ""
        self.field = field
        self.columns = columns
    }

    /// A lift logged in weight and reps.
    init(loadLb: Double?, reps: Int?, rpe: Double? = nil, field: Field = .weight) {
        self.init(
            SetInput(type: .working, loadLb: loadLb, reps: reps, rpe: rpe),
            columns: SetColumns(tracking: .weightReps, loadMode: .weight), field: field)
    }

    /// The set as typed, in the shape the math and the store read.
    var input: SetInput {
        SetInput(
            type: .working, loadLb: loadLb, reps: repCount, rpe: rpe, durationS: durationS, distanceM: distanceM)
    }

    /// True when the set can be logged: its measure in, and a weight when
    /// the exercise needs one.
    func isComplete(needsWeight: Bool) -> Bool {
        columns.isComplete(input, needsWeight: needsWeight)
    }

    var loadLb: Double? { typedLoad(weight) }
    var repCount: Int? { Int(reps) }
    var durationS: Double? { TimeDigits.seconds(timeDigits) }
    /// "1:30" while typing.
    var timeText: String { TimeDigits.text(timeDigits) }
    var distanceM: Double? {
        guard let value = Double(distance), let scale else { return nil }
        return scale.metres(fromValue: value)
    }
    var rpe: Double? {
        guard let value = Int(rpeText), (6...10).contains(value) else { return nil }
        return Double(value)
    }

    /// The distance scale of the set's distance column, if it has one.
    var scale: DistanceUnit? {
        for case .distance(let scale) in columns.columns { return scale }
        return nil
    }

    mutating func focus(_ field: Field) {
        self.field = field
        replaces = true
    }

    /// Sets the weight and the measure at once, as "Same as set 1" does.
    mutating func fill(_ set: SetInput) {
        weight = set.loadLb.map { loadText($0) } ?? weight
        reps = set.reps.map(String.init) ?? reps
        timeDigits = set.durationS.map(TimeDigits.digits) ?? timeDigits
        if set.distanceM != nil { distance = Self.distanceText(set.distanceM, columns: columns) }
        replaces = true
    }

    /// Empties the focused field, so the next key starts it afresh.
    mutating func clear() {
        write("")
        replaces = true
    }

    /// Sets the focused field to a shortcut's value, as the chips under the fields do.
    mutating func set(_ value: Double) {
        switch field {
        case .weight: weight = loadText(value)
        case .reps: reps = String(Int(value))
        case .time: timeDigits = TimeDigits.digits(value)
        case .distance: distance = decimalText(value)
        case .rpe: rpeText = RPE.isValid(value) ? String(Int(value)) : rpeText
        }
        replaces = true
    }

    /// The field Next moves to: along the set's columns, then RPE.
    func next(asksRPE: Bool) -> Field? {
        let order = columns.columns.map(Field.init) + (asksRPE ? [.rpe] : [])
        guard let index = order.firstIndex(of: field), index + 1 < order.count else { return nil }
        return order[index + 1]
    }

    /// A tap on an RPE chip: picks it, or clears it when it was already picked.
    mutating func pick(rpe value: Double) {
        rpeText = rpe == value ? "" : String(Int(value))
        replaces = true
    }

    mutating func press(_ key: Key) {
        var text = text(of: field)
        if replaces, key != .delete { text = "" }
        replaces = false
        switch key {
        case .delete:
            text = String(text.dropLast())
        case .point:
            guard field == .weight || field == .distance, !text.contains(".") else { return }
            text = text.isEmpty ? "0." : text + "."
        case .digit(let digit):
            text = accept(text + String(digit)) ?? text
        }
        write(text)
    }

    /// What a field shows in its row while typing: "240", "8", "1:30", "40".
    func display(_ field: Field) -> String {
        field == .time ? timeText : text(of: field)
    }

    /// True when the focused field takes a decimal point.
    var allowsPoint: Bool { field == .weight || field == .distance }
}

extension SetEntry {
    fileprivate mutating func write(_ text: String) {
        switch field {
        case .weight: weight = text
        case .reps: reps = text
        case .time: timeDigits = text
        case .distance: distance = text
        case .rpe: rpeText = text
        }
    }

    fileprivate func text(of field: Field) -> String {
        switch field {
        case .weight: weight
        case .reps: reps
        case .time: timeDigits
        case .distance: distance
        case .rpe: rpeText
        }
    }

    /// The new text when it is still a number this field can hold: weight to
    /// 2000 lb and distance with two decimal places, reps to 100, time to
    /// h:mm:ss and RPE to 10.
    fileprivate func accept(_ text: String) -> String? {
        let trimmed = text.hasPrefix("0") && !text.hasPrefix("0.") && text.count > 1 ? String(text.dropFirst()) : text
        switch field {
        case .weight:
            if let point = trimmed.firstIndex(of: "."), trimmed.distance(from: point, to: trimmed.endIndex) > 2 {
                return nil
            }
            return (Double(trimmed) ?? 0) <= Self.maxWeight ? trimmed : nil
        case .distance:
            if let point = trimmed.firstIndex(of: "."), trimmed.distance(from: point, to: trimmed.endIndex) > 3 {
                return nil
            }
            return (Double(trimmed) ?? 0) <= Self.maxDistance ? trimmed : nil
        case .reps:
            return (Int(trimmed) ?? 0) <= Self.maxReps ? trimmed : nil
        case .time:
            return trimmed.count <= TimeDigits.maxDigits ? trimmed : nil
        case .rpe:
            return (Int(trimmed) ?? 0) <= 10 ? trimmed : nil
        }
    }

    /// Metres as the field shows them: "40" yards, "1.6" miles.
    fileprivate static func distanceText(_ metres: Double?, columns: SetColumns) -> String {
        guard let metres else { return "" }
        for case .distance(let scale) in columns.columns {
            return decimalText(scale.value(ofMetres: metres))
        }
        return ""
    }
}
