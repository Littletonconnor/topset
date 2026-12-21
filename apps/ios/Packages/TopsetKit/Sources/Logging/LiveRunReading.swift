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
    /// It and the averages move on every `steadyEvery` seconds, so they read calmly.
    let recentPace: Double?
    /// Seconds per mile (or km) over the whole run, nil before 50 m.
    let avgPace: Double?
    /// Miles (or km) an hour over the whole run, 0 until it has moved.
    let avgSpeed: Double
    /// The latest heart rate from the last ten minutes, and its age in seconds.
    let heart: (bpm: Int, age: Double)?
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
        let steady = track.startedAt.addingTimeInterval(
            (date.timeIntervalSince(track.startedAt) / Self.steadyEvery).rounded(.down) * Self.steadyEvery)
        let moved = track.moved(by: steady)
        recentPace = track.isPaused ? nil : track.recentPace(at: steady)
        avgPace = moved.metres >= 50 ? RunRecords.pace(metres: moved.metres, seconds: moved.seconds, unit: unit) : nil
        avgSpeed = moved.seconds >= 1 ? moved.metres / unit.metres / moved.seconds * 3600 : 0
        heart = track.isPaused ? nil : track.latestBpm(at: date)
        zone = heart.flatMap { $0.age <= 15 ? zones.zone(of: Double($0.bpm)) : nil }
        wholeSplits = track.wholeSplits
        splitSeconds = track.splitSeconds(at: date)
    }

    /// Miles (or km) an hour over the last half minute, nil standing still.
    var recentSpeed: Double? { recentPace.flatMap { $0 > 0 ? 3600 / $0 : nil } }
    /// Seconds between changes of mile time and speed: often enough to follow
    /// a change of pace, calm enough to read mid-stride.
    static let steadyEvery = 5.0
    func speedText(_ speed: Double) -> String { String(format: "%.1f", speed) }
    var speedUnitText: String { unit == .mi ? "mph" : "km/h" }

    var distanceText: String { String(format: "%.2f", DistanceUnit.long.value(ofMetres: metres)) }
    var unitText: String { unit == .mi ? "mi" : "km" }
    var paceUnitText: String { unit == .mi ? "/mi" : "/km" }
}
