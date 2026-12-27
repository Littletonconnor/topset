// What happens during a tracked run or walk, one line of text each, so the
// phone can write every reading down as it arrives and play them back into the
// same `RunTrack` if the app closes halfway.

import Foundation

/// One thing that moved a tracked run or walk on.
public enum RunEvent: Sendable, Equatable {
    case fix(RunTrack.Fix)
    case beat(bpm: Double, at: Date)
    /// The pedometer's total since the start, and the phone's own distance for it.
    case steps(total: Int, phoneMetres: Double?, at: Date)
    case pause(Date)
    case resume(Date)
    /// The app came back while the lifter kept going, with the ground their
    /// steps covered meanwhile; nil when nothing counted them.
    case reopened(metres: Double?, at: Date)

    /// A treadmill's clock went on; without steps its distance goes on at the belt's pace.
    case tick(Date)
    /// The distance on the treadmill's own display.
    case display(metres: Double, at: Date)
    /// The speed on the treadmill's own display, in metres a second.
    case speed(Double, at: Date)

    public var at: Date {
        switch self {
        case .fix(let fix): fix.at
        case .beat(_, let at), .steps(_, _, let at), .reopened(_, let at), .display(_, let at),
            .speed(_, let at):
            at
        case .pause(let at), .resume(let at), .tick(let at): at
        }
    }

    /// "f 788918400.0 40.1 -74.2 5.0 12.5": a letter, the time, then the
    /// values, with "-" for one that is missing. Swift prints a `Double` so
    /// that reading it back gives the same number, so a replay is exact.
    public var line: String {
        let time = String(at.timeIntervalSinceReferenceDate)
        switch self {
        case .fix(let fix):
            return "f \(time) \(fix.latitude) \(fix.longitude) \(fix.accuracy) \(Self.text(fix.altitude))"
        case .beat(let bpm, _): return "b \(time) \(bpm)"
        case .steps(let total, let phoneMetres, _): return "s \(time) \(total) \(Self.text(phoneMetres))"
        case .pause: return "p \(time)"
        case .resume: return "r \(time)"
        case .reopened(let metres, _): return "o \(time) \(Self.text(metres))"
        case .tick: return "t \(time)"
        case .display(let metres, _): return "d \(time) \(metres)"
        case .speed(let speed, _): return "v \(time) \(speed)"
        }
    }

    /// Nil for a line that was cut short or isn't one of these.
    public init?(line: some StringProtocol) {
        let parts = line.split(separator: " ")
        guard parts.count >= 2, let time = Self.number(parts[1]) else { return nil }
        let at = Date(timeIntervalSinceReferenceDate: time)
        switch (parts[0], parts.count) {
        case ("f", 6):
            guard let latitude = Self.number(parts[2]), let longitude = Self.number(parts[3]),
                let accuracy = Self.number(parts[4])
            else { return nil }
            self = .fix(
                RunTrack.Fix(
                    at: at, latitude: latitude, longitude: longitude, accuracy: accuracy,
                    altitude: Self.number(parts[5])))
        case ("b", 3):
            guard let bpm = Self.number(parts[2]) else { return nil }
            self = .beat(bpm: bpm, at: at)
        case ("s", 4):
            guard let total = Int(parts[2]) else { return nil }
            self = .steps(total: total, phoneMetres: Self.number(parts[3]), at: at)
        case ("p", 2): self = .pause(at)
        case ("r", 2): self = .resume(at)
        case ("o", 3): self = .reopened(metres: Self.number(parts[2]), at: at)
        case ("t", 2): self = .tick(at)
        case ("d", 3):
            guard let metres = Self.number(parts[2]) else { return nil }
            self = .display(metres: metres, at: at)
        case ("v", 3):
            guard let speed = Self.number(parts[2]) else { return nil }
            self = .speed(speed, at: at)
        default: return nil
        }
    }

    private static func text(_ value: Double?) -> String { value.map { String($0) } ?? "-" }

    private static func number(_ text: some StringProtocol) -> Double? {
        guard let value = Double(text), value.isFinite else { return nil }
        return value
    }
}

extension RunTrack {
    /// Moves the track on by one event, live or played back.
    public mutating func apply(_ event: RunEvent) {
        switch event {
        case .fix(let fix): add(fix)
        case .beat(let bpm, let at): add(bpm: bpm, at: at)
        case .steps(let total, let phoneMetres, let at): add(steps: total, phoneMetres: phoneMetres, at: at)
        case .pause(let at): pause(at: at)
        case .resume(let at): resume(at: at)
        case .reopened(let metres, let at): reopen(metres: metres, at: at)
        case .tick(let at): keepPace(at: at)
        case .display(let metres, let at): setTreadmill(metres: metres, at: at)
        case .speed(let speed, let at): setBelt(speed: speed, at: at)
        }
    }
}
