// Wilks: a powerlifting total scaled by body weight, so lifters of different
// sizes can compare. The original formula: total in kg × 500 over a
// fifth-order polynomial of body weight in kg, with one set of coefficients
// for men and one for women. Only the plain barbell squat, bench press and
// deadlift count.
// Ported from packages/training/src/wilks.ts.

import Foundation

public enum Wilks {
    public enum Scale: String, Codable, CaseIterable, Sendable {
        case men
        case women

        /// The scale for a profile's sex ("male", "female"), or nil when it names neither.
        public init?(sex: String?) {
            switch sex {
            case "male": self = .men
            case "female": self = .women
            default: return nil
            }
        }

        /// The profile's sex for this scale.
        public var sex: String { self == .men ? "male" : "female" }
    }

    /// The catalog ids that make a Wilks total, in the order a meet runs them.
    public static let lifts = ["back-squat", "barbell-bench-press", "deadlift"]

    private static let coefficients: [Scale: [Double]] = [
        .men: [-216.047_514_4, 16.260_633_9, -0.002_388_645, -0.001_137_32, 7.018_63e-6, -1.291e-8],
        .women: [594.317_477_755_82, -27.238_425_364_47, 0.821_122_268_71, -0.009_307_339_13, 4.731_582e-5, -9.054e-8],
    ]

    /// The body weights, in kg, the formula was fitted over; past them it scores as the edge.
    private static let rangeKg: [Scale: ClosedRange<Double>] = [.men: 40...201.9, .women: 26.51...154.53]

    /// The multiplier for one kg of total at this body weight.
    public static func coefficient(bodyweightLb: Double, scale: Scale) -> Double {
        let range = rangeKg[scale] ?? 40...201.9
        let kg = min(range.upperBound, max(range.lowerBound, bodyweightLb * WeightUnit.kilogramsPerPound))
        var power = 1.0
        var denominator = 0.0
        for value in coefficients[scale] ?? [] {
            denominator += value * power
            power *= kg
        }
        return 500 / denominator
    }

    /// Wilks points for a load in pounds (a total, or one lift's share of it), to a tenth.
    public static func points(_ totalLb: Double, bodyweightLb: Double, scale: Scale) -> Double {
        roundHalfUp(totalLb * WeightUnit.kilogramsPerPound * coefficient(bodyweightLb: bodyweightLb, scale: scale) * 10)
            / 10
    }
}
