import Foundation
import Training

/// A best set earlier builds saved as words, "185 × 8 @ 8", in whatever unit
/// the lifter read that day, which the words don't name.
enum SavedSetText {
    /// An est. max is at most this many times the weight it came from; a
    /// weight saved in kilograms looks at least 2.2 times lighter than its
    /// est. max in pounds.
    static let kilogramRatio = 2.0

    /// The words in the lifter's unit now. The est. max, always in pounds,
    /// says which unit the weight was saved in.
    static func current(_ text: String, e1rmLb: Double?, unit: WeightUnit = .current) -> String {
        let parts = text.components(separatedBy: " × ")
        guard parts.count == 2, let load = Double(parts[0]), load > 0, let e1rmLb else { return text }
        let saved: WeightUnit = e1rmLb / load > kilogramRatio ? .kilograms : .pounds
        guard saved != unit else { return text }
        return "\(loadText(saved.toPounds(load), unit: unit)) × \(parts[1])"
    }
}
