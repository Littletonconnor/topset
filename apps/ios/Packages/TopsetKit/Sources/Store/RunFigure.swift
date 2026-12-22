import Contracts
import Foundation
import Training

/// A small figure under a run's or walk's time and distance, already in
/// words. The finished page and a past one read the same ones in the same order.
public struct RunFigure: Identifiable, Equatable, Sendable {
    public var label: String
    public var value: String
    public var unit: String?
    /// Heart rate, which shows in its red.
    public var isHeart = false
    public var id: String { label }

    /// Mile time and speed, then heart rate, steps and climb, each only when
    /// it was measured.
    public static func all(
        metres: Double, seconds: Double?, detail: RunDetailRecord?, unit: RunUnit
    ) -> [RunFigure] {
        let mile = unit == .mi
        var out: [RunFigure] = []
        if let pace = RunRecords.pace(metres: metres, seconds: seconds, unit: unit), pace > 0 {
            out.append(
                RunFigure(
                    label: mile ? String(localized: "Mile time") : String(localized: "Km time"), value: timeText(pace)))
            out.append(
                RunFigure(
                    label: String(localized: "Avg speed"), value: String(format: "%.1f", 3600 / pace),
                    unit: mile ? "mph" : "km/h"))
        }
        if let bpm = detail?.avgBpm {
            out.append(
                RunFigure(label: String(localized: "Avg heart rate"), value: "\(bpm)", unit: "bpm", isHeart: true))
        }
        if let bpm = detail?.maxBpm {
            out.append(
                RunFigure(label: String(localized: "Max heart rate"), value: "\(bpm)", unit: "bpm", isHeart: true))
        }
        if let steps = detail?.steps, steps > 0 {
            out.append(RunFigure(label: String(localized: "Steps"), value: steps.formatted()))
        }
        if let metres = detail?.elevationGainM {
            let climb = mile ? metres / DistanceSymbol.metresPerYard * 3 : metres
            out.append(
                RunFigure(
                    label: String(localized: "Climb"), value: "\(Int(climb.rounded()))", unit: mile ? "ft" : "m"))
        }
        return out
    }
}
