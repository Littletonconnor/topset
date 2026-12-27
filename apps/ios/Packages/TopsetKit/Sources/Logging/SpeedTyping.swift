import Foundation
import Training

/// A speed as the lifter types it off the display: "3.0" mph, or km/h.
nonisolated enum SpeedTyping {
    static func text(_ speed: Double, unit: RunUnit) -> String {
        String(format: "%.1f", speed * 3600 / unit.metres)
    }

    /// Metres a second; nil for nothing, zero, or faster than anyone runs.
    static func speed(_ text: String, unit: RunUnit) -> Double? {
        let typed = Double(text.replacingOccurrences(of: ",", with: "."))
        guard let speed = typed.map({ $0 * unit.metres / 3600 }), speed > 0, speed <= RunTrack.fastestSpeed else {
            return nil
        }
        return speed
    }
}
