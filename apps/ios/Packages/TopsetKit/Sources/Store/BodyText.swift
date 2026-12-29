import Contracts
import Foundation
import Training

/// What a lifter reads and types for a body measure: weight in their unit,
/// lengths in inches beside pounds and centimetres beside kilograms, body fat
/// in percent. The store keeps pounds and inches; only these convert.
public enum BodyText {
    public static let centimetresPerInch = 2.54

    /// "in" or "cm": the length a lifter reads beside their weight unit.
    public static func lengthSymbol(_ unit: WeightUnit = .current) -> String {
        unit == .kilograms ? "cm" : "in"
    }

    /// "Waist", "Upper arm", "Weight".
    public static func title(_ kind: MetricKind) -> String {
        switch kind {
        case .bodyweightLb: "Weight"
        case .bodyFatPct: "Body fat"
        case .waistIn: "Waist"
        case .chestIn: "Chest"
        case .hipsIn: "Hips"
        case .neckIn: "Neck"
        case .shouldersIn: "Shoulders"
        case .upperArmIn: "Upper arm"
        case .forearmIn: "Forearm"
        case .thighIn: "Thigh"
        case .calfIn: "Calf"
        case .hrvMs: "Heart rate variability"
        case .restingHrBpm: "Resting heart rate"
        case .sleepMin: "Sleep"
        }
    }

    /// The symbol after the number: "lb", "kg", "in", "cm" or "%".
    public static func symbol(_ kind: MetricKind, unit: WeightUnit = .current) -> String {
        if kind == .bodyweightLb { return unit.symbol }
        if kind == .bodyFatPct { return "%" }
        return lengthSymbol(unit)
    }

    /// The stored value as the lifter reads it, unrounded.
    public static func shown(_ kind: MetricKind, _ value: Double, unit: WeightUnit = .current) -> Double {
        if kind == .bodyweightLb { return unit.fromPounds(value) }
        if MetricKind.lengths.contains(kind), unit == .kilograms { return value * centimetresPerInch }
        return value
    }

    /// The number alone, to a tenth: "182.4", "85.1", "16".
    public static func number(_ kind: MetricKind, _ value: Double, unit: WeightUnit = .current) -> String {
        decimalText((shown(kind, value, unit: unit) * 10).rounded() / 10)
    }

    /// The same words for a value already in the lifter's unit, as the body chart plots it.
    public static func spoken(_ kind: MetricKind, shown value: Double, unit: WeightUnit = .current) -> String {
        let number = decimalText((value * 10).rounded() / 10)
        return kind == .bodyFatPct ? "\(number)%" : "\(number) \(symbol(kind, unit: unit))"
    }

    /// "182.4 lb", "82.7 kg", "33.5 in", "85.1 cm", "16%".
    public static func text(_ kind: MetricKind, _ value: Double, unit: WeightUnit = .current) -> String {
        let number = number(kind, value, unit: unit)
        return kind == .bodyFatPct ? "\(number)%" : "\(number) \(symbol(kind, unit: unit))"
    }

    /// "Down 1.6 lb over 4 weeks", "Up 0.5 in over 4 weeks", "Same as 4 weeks ago".
    /// Direction only: whether that is good depends on the lifter's goal.
    public static func change(_ kind: MetricKind, _ change: Double, unit: WeightUnit = .current) -> String {
        guard (shown(kind, abs(change), unit: unit) * 10).rounded() != 0 else { return "Same as 4 weeks ago" }
        return "\(change > 0 ? "Up" : "Down") \(text(kind, abs(change), unit: unit)) over 4 weeks"
    }

    /// A number the lifter typed, stored the store's way (pounds, inches,
    /// percent). Nil for anything that isn't a plausible number. Accepts a comma.
    public static func typed(_ kind: MetricKind, _ text: String, unit: WeightUnit = .current) -> Double? {
        let cleaned = String(text.filter { $0 != " " }.map { $0 == "," ? "." : $0 })
        guard let value = Double(cleaned), value.isFinite, value > 0 else { return nil }
        if kind == .bodyweightLb { return unit.toPounds(value) }
        if kind == .bodyFatPct { return value < 100 ? value : nil }
        return unit == .kilograms ? value / centimetresPerInch : value
    }
}
