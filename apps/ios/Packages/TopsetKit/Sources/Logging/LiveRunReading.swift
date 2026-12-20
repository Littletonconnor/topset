import Foundation
import Training

/// One second of a live run, read once so every page shows the same numbers.
struct LiveRunReading {
    let seconds: Double
    let metres: Double
    let unit: RunUnit
    let paused: Bool
    let weakSignal: Bool
    /// Seconds per mile (or km) over the last half minute, nil standing still.
    let recentPace: Double?
    /// Seconds per mile (or km) over the whole run, nil before 50 m.
    let avgPace: Double?
    let bpm: Int?
    let zone: Int?
    let wholeSplits: Int
    let splitProgress: Double

    init(track: RunTrack, at date: Date, unit: RunUnit, zones: HeartZones) {
        seconds = track.seconds(at: date)
        metres = track.metres
        self.unit = unit
        paused = track.isPaused
        weakSignal = track.weakSignal(at: date)
        recentPace = track.isPaused ? nil : track.recentPace(at: date)
        avgPace = track.metres >= 50 ? RunRecords.pace(metres: track.metres, seconds: seconds, unit: unit) : nil
        bpm = track.isPaused ? nil : track.currentBpm(at: date)
        zone = bpm.flatMap { zones.zone(of: Double($0)) }
        wholeSplits = track.wholeSplits
        splitProgress = track.splitProgress
    }

    var distanceText: String { String(format: "%.2f", DistanceUnit.long.value(ofMetres: metres)) }
    var unitText: String { unit == .mi ? "mi" : "km" }
    var paceUnitText: String { unit == .mi ? "/mi" : "/km" }
}
