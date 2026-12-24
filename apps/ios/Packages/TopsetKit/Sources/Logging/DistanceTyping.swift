import Foundation
import Training

/// A distance as the lifter types it.
nonisolated enum DistanceTyping {
    /// "2.41", or "4180" for a rower.
    static func text(_ metres: Double, scale: DistanceUnit) -> String {
        let value = scale.value(ofMetres: metres)
        return scale == .long ? String(format: "%.2f", value) : String(Int(value))
    }

    /// Nil for nothing, zero, or further than anyone goes.
    static func metres(_ text: String, scale: DistanceUnit) -> Double? {
        let typed = Double(text.replacingOccurrences(of: ",", with: "."))
        guard let metres = typed.map({ scale.metres(fromValue: $0) }), metres > 0, metres < 1_600_000 else {
            return nil
        }
        return metres
    }
}
