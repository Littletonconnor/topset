import Contracts
import Foundation
import Training

/// What was measured of one piece of cardio.
public struct CardioMeasures: Sendable {
    public var exerciseID: String
    /// 0 when nothing measured a distance.
    public var metres: Double
    public var seconds: Double?
    public var detail: RunDetailRecord?

    public init(exerciseID: String, metres: Double, seconds: Double?, detail: RunDetailRecord?) {
        self.exerciseID = exerciseID
        self.metres = metres
        self.seconds = seconds
        self.detail = detail
    }
}

/// A small figure under a run's, ride's or other cardio's time and distance, already in
/// words. The finished page and a past one read the same ones in the same order.
public struct RunFigure: Identifiable, Equatable, Sendable {
    public var label: String
    public var value: String
    public var unit: String?
    /// Heart rate, which shows in its red.
    public var isHeart = false
    public var id: String { label }

    /// Mile time and speed on foot, speed on a ride, 500 m time on a rower;
    /// then heart rate, steps and climb, each only when it was measured.
    public static func all(_ measured: CardioMeasures, unit: RunUnit) -> [RunFigure] {
        let (exerciseID, metres) = (measured.exerciseID, measured.metres)
        let (seconds, detail) = (measured.seconds, measured.detail)
        let mile = unit == .mi
        var out: [RunFigure] = []
        if scale(of: exerciseID) == .metres {
            if let split = splitTime(metres: metres, seconds: seconds) {
                out.append(RunFigure(label: String(localized: "500 m time"), value: timeText(split)))
            }
        } else if let pace = RunRecords.pace(metres: metres, seconds: seconds, unit: unit), pace > 0 {
            if CardioExercises.isOnFoot(exerciseID) {
                out.append(
                    RunFigure(
                        label: mile ? String(localized: "Mile time") : String(localized: "Km time"),
                        value: timeText(pace)))
            }
            if let speed = speed(metres: metres, seconds: seconds, unit: unit) {
                out.append(
                    RunFigure(
                        label: String(localized: "Avg speed"), value: speedText(speed), unit: speedUnit(unit)))
            }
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
            let climb = climb(metres, unit: unit)
            out.append(RunFigure(label: String(localized: "Climb"), value: climb.value, unit: climb.unit))
        }
        return out
    }

    /// "118" and "ft", or metres for a lifter on kilometres.
    public static func climb(_ metres: Double, unit: RunUnit) -> (value: String, unit: String) {
        let climb = unit == .mi ? metres / DistanceSymbol.metresPerYard * 3 : metres
        return ("\(Int(climb.rounded()))", unit == .mi ? "ft" : "m")
    }

    /// Miles or km an hour, to the tenth it is shown in, so two rides that read the same are the same.
    public static func speed(metres: Double, seconds: Double?, unit: RunUnit) -> Double? {
        guard let seconds, seconds > 0, metres > 0 else { return nil }
        return (metres / unit.metres / seconds * 36_000).rounded() / 10
    }

    /// "13.4".
    public static func speedText(_ speed: Double) -> String { String(format: "%.1f", speed) }

    /// "mph" or "km/h".
    public static func speedUnit(_ unit: RunUnit) -> String { unit == .mi ? "mph" : "km/h" }

    /// Whole seconds each 500 m took.
    public static func splitTime(metres: Double, seconds: Double?) -> Double? {
        guard let seconds, seconds > 0, metres > 0 else { return nil }
        return (seconds / metres * 500).rounded()
    }

    /// Miles or km for a run or a ride, metres for a rower or a swim.
    public static func scale(of exerciseID: String) -> DistanceUnit {
        Catalog.exercise(exerciseID)?.distanceUnit ?? .long
    }

    /// The distance as one large figure, "9.60" and "mi" or "4,180" and "m"; nil when nothing measured one.
    public static func distance(_ metres: Double, exerciseID: String) -> (value: String, unit: String)? {
        guard metres > 0 else { return nil }
        let scale = scale(of: exerciseID)
        let value = scale.value(ofMetres: metres)
        let text = scale == .long ? String(format: "%.2f", value) : Int(value).formatted()
        return (text, scale.symbol().rawValue)
    }
}
