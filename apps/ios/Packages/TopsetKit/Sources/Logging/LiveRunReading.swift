import Foundation
import Training

/// One second of a live run, read once so every page shows the same numbers.
struct LiveRunReading {
    let seconds: Double
    let metres: Double
    let unit: RunUnit
    let paused: Bool
    let weakSignal: Bool
    /// A treadmill with no steps for a while: the phone isn't on the lifter.
    let stepsQuiet: Bool
    /// Seconds per mile (or km) over the last half minute, nil standing still.
    let recentPace: Double?
    /// Seconds per mile (or km) over the whole run, nil before 50 m.
    let avgPace: Double?
    let bpm: Int?
    let zone: Int?
    let wholeSplits: Int
    /// Seconds into the mile (or km) you're on.
    let splitSeconds: Double

    init(track: RunTrack, at date: Date, unit: RunUnit, zones: HeartZones) {
        seconds = track.seconds(at: date)
        metres = track.metres
        self.unit = unit
        paused = track.isPaused
        weakSignal = track.weakSignal(at: date)
        stepsQuiet = track.stepsQuiet(at: date)
        recentPace = track.isPaused ? nil : track.recentPace(at: date)
        avgPace = track.metres >= 50 ? RunRecords.pace(metres: track.metres, seconds: seconds, unit: unit) : nil
        bpm = track.isPaused ? nil : track.currentBpm(at: date)
        zone = bpm.flatMap { zones.zone(of: Double($0)) }
        wholeSplits = track.wholeSplits
        splitSeconds = track.splitSeconds(at: date)
    }

    /// Miles (or km) an hour over the last half minute, nil standing still.
    var recentSpeed: Double? { recentPace.flatMap { $0 > 0 ? 3600 / $0 : nil } }
    /// Miles (or km) an hour over the whole run.
    var avgSpeed: Double? { avgPace.flatMap { $0 > 0 ? 3600 / $0 : nil } }
    func speedText(_ speed: Double) -> String { String(format: "%.1f", speed) }
    var speedUnitText: String { unit == .mi ? "mph" : "km/h" }

    var distanceText: String { String(format: "%.2f", DistanceUnit.long.value(ofMetres: metres)) }
    var unitText: String { unit == .mi ? "mi" : "km" }
    var paceUnitText: String { unit == .mi ? "/mi" : "/km" }
}
