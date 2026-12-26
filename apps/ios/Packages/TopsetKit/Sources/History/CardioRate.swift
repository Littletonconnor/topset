import Foundation
import Store
import Training

/// How fast a kind of cardio reads: a mile time on foot, a speed on a bike,
/// and the time each 500 m took on a rower or in a pool.
nonisolated enum CardioRate: Hashable, Sendable {
    case mileTime, speed, splitTime

    static func of(_ exerciseID: String) -> CardioRate {
        if CardioExercises.isOnFoot(exerciseID) { return .mileTime }
        return RunFigure.scale(of: exerciseID) == .metres ? .splitTime : .speed
    }

    var lessIsBetter: Bool { self != .speed }

    /// Seconds, or miles (or km) an hour; nil without both a distance and a time.
    func value(metres: Double, seconds: Double?, unit: RunUnit) -> Double? {
        switch self {
        case .mileTime: RunRecords.pace(metres: metres, seconds: seconds, unit: unit)
        case .speed: RunFigure.speed(metres: metres, seconds: seconds, unit: unit)
        case .splitTime: RunFigure.splitTime(metres: metres, seconds: seconds)
        }
    }

    func value(_ run: RunSummary, unit: RunUnit) -> Double? {
        value(metres: run.metres, seconds: run.seconds, unit: unit)
    }

    /// Over all of them together, by those that have both a distance and a time.
    func average(_ runs: [RunSummary], unit: RunUnit) -> Double? {
        let timed = runs.filter { $0.metres > 0 && ($0.seconds ?? 0) > 0 }
        return value(
            metres: timed.map(\.metres).reduce(0, +), seconds: timed.compactMap(\.seconds).reduce(0, +), unit: unit)
    }

    /// "Mile time", "Speed" or "500 m time".
    func title(_ unit: RunUnit) -> String {
        switch self {
        case .mileTime: RunningWords(unit: unit).paceTitle
        case .speed: String(localized: "Speed")
        case .splitTime: String(localized: "500 m time")
        }
    }

    /// "9:16" or "13.4 mph", under a title that says which.
    func text(_ value: Double, unit: RunUnit) -> String {
        self == .speed ? "\(RunFigure.speedText(value)) \(RunFigure.speedUnit(unit))" : timeText(value)
    }

    /// "9:16 /mi", "13.4 mph" or "2:05 /500 m", where nothing else says which.
    func textAlone(_ value: Double, unit: RunUnit) -> String {
        switch self {
        case .mileTime: RunningWords(unit: unit).pace(value)
        case .speed: text(value, unit: unit)
        case .splitTime: String(localized: "\(timeText(value)) /500 m")
        }
    }
}
