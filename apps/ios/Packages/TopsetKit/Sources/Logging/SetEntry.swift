import Foundation
import Training

/// What the lifter types on the set keypad: weight, reps and RPE as text, and
/// which of them the keys go to. The first key after a field gains focus replaces
/// its value, like a calculator, so typing 240 over a pre-filled 235 is three
/// taps.
struct SetEntry: Equatable {
    enum Field: Equatable {
        case weight, reps, rpe
    }

    enum Key: Equatable {
        case digit(Int)
        case point
        case delete
    }

    private(set) var weight: String
    private(set) var reps: String
    /// RPE as typed; only a whole 6–10 counts, so "1" waits for the "0" of 10.
    private(set) var rpeText: String
    private(set) var field: Field
    /// True until the first key after focusing a field; that key replaces the value.
    private(set) var replaces = true

    static let maxWeight = 2000.0
    /// The most the second field takes: 100 reps, or an hour for a timed set.
    let maxReps: Int

    init(loadLb: Double?, reps: Int?, rpe: Double? = nil, field: Field = .weight, timed: Bool = false) {
        weight = loadLb.map { loadText($0) } ?? ""
        self.reps = reps.map(String.init) ?? ""
        rpeText = rpe.map { String(Int($0.rounded(.up))) } ?? ""
        self.field = field
        maxReps = timed ? 3600 : 100
    }

    /// True when the set can be logged: reps above zero, and a weight when
    /// the exercise takes one.
    func isComplete(needsWeight: Bool) -> Bool {
        (repCount ?? 0) > 0 && (!needsWeight || loadLb != nil)
    }

    var loadLb: Double? { typedLoad(weight) }
    var repCount: Int? { Int(reps) }
    var rpe: Double? {
        guard let value = Int(rpeText), (6...10).contains(value) else { return nil }
        return Double(value)
    }

    mutating func focus(_ field: Field) {
        self.field = field
        replaces = true
    }

    /// Sets both values at once, as "Same as set 1" does.
    mutating func fill(loadLb: Double?, reps: Int?) {
        weight = loadLb.map { loadText($0) } ?? weight
        self.reps = reps.map(String.init) ?? self.reps
        replaces = true
    }

    /// Empties the focused field, so the next key starts it afresh.
    mutating func clear() {
        switch field {
        case .weight: weight = ""
        case .reps: reps = ""
        case .rpe: rpeText = ""
        }
        replaces = true
    }

    /// Sets the focused field to a shortcut's value, as the chips under the fields do.
    mutating func set(_ value: Double) {
        switch field {
        case .weight: weight = loadText(value)
        case .reps: reps = String(Int(value))
        case .rpe: rpeText = RPE.isValid(value) ? String(Int(value)) : rpeText
        }
        replaces = true
    }

    /// The field Next moves to: weight → reps → RPE, skipping what the set doesn't take.
    static func next(after field: Field, asksRPE: Bool) -> Field? {
        switch field {
        case .weight: .reps
        case .reps: asksRPE ? .rpe : nil
        case .rpe: nil
        }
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
            guard field == .weight, !text.contains(".") else { return }
            text = text.isEmpty ? "0." : text + "."
        case .digit(let digit):
            text = accept(text + String(digit)) ?? text
        }
        switch field {
        case .weight: weight = text
        case .reps: reps = text
        case .rpe: rpeText = text
        }
    }

    private func text(of field: Field) -> String {
        switch field {
        case .weight: weight
        case .reps: reps
        case .rpe: rpeText
        }
    }

    /// The new text when it is still a number this field can hold: weight to
    /// 2000 lb with one decimal place, reps to 100, seconds to 3600 and RPE to 10.
    private func accept(_ text: String) -> String? {
        let trimmed = text.hasPrefix("0") && !text.hasPrefix("0.") && text.count > 1 ? String(text.dropFirst()) : text
        switch field {
        case .weight:
            if let point = trimmed.firstIndex(of: "."), trimmed.distance(from: point, to: trimmed.endIndex) > 2 {
                return nil
            }
            return (Double(trimmed) ?? 0) <= Self.maxWeight ? trimmed : nil
        case .reps:
            return (Int(trimmed) ?? 0) <= maxReps ? trimmed : nil
        case .rpe:
            return (Int(trimmed) ?? 0) <= 10 ? trimmed : nil
        }
    }
}
