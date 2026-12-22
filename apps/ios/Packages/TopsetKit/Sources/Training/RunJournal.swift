// The record of a tracked run or walk in progress: what was started, then
// every event. Playing it back gives the run as it was when the app closed.

import Foundation

/// A run or walk in progress as text: a header line, then one `RunEvent` a line.
public struct RunJournal: Sendable {
    /// What was started, on the first line: "topset-run 1 788918400.0 walk indoor 1609.344".
    public struct Header: Sendable, Equatable {
        public var startedAt: Date
        public var walking: Bool
        public var treadmill: Bool
        /// A mile or a km, as the lifter had it at the start.
        public var unitMetres: Double

        public init(startedAt: Date, walking: Bool, treadmill: Bool, unitMetres: Double) {
            self.startedAt = startedAt
            self.walking = walking
            self.treadmill = treadmill
            self.unitMetres = unitMetres
        }

        private static let name = "topset-run"
        private static let version = "1"

        public var line: String {
            let time = String(startedAt.timeIntervalSinceReferenceDate)
            let gait = walking ? "walk" : "run"
            let place = treadmill ? "indoor" : "outdoor"
            return "\(Self.name) \(Self.version) \(time) \(gait) \(place) \(unitMetres)"
        }

        /// Reads the first line of `text`; nil when that isn't a run in progress.
        public init?(_ text: String) {
            let parts = text.prefix { $0 != "\n" }.split(separator: " ")
            guard parts.count == 6, parts[0] == Self.name, parts[1] == Self.version, let time = Double(parts[2]),
                ["walk", "run"].contains(parts[3]), ["indoor", "outdoor"].contains(parts[4]),
                let unitMetres = Double(parts[5]), unitMetres > 0
            else { return nil }
            startedAt = Date(timeIntervalSinceReferenceDate: time)
            walking = parts[3] == "walk"
            treadmill = parts[4] == "indoor"
            self.unitMetres = unitMetres
        }
    }

    public let header: Header
    /// The run as it was at the last event.
    public let track: RunTrack
    /// When the last event happened: how long the app has been away.
    public let lastAt: Date

    /// Plays `text` back. A line cut short by the crash is skipped. `stride`
    /// is what a treadmill's steps are measured with.
    public init?(_ text: String, stride: StepStride?) {
        guard let header = Header(text) else { return nil }
        var track = RunTrack(
            startedAt: header.startedAt, unitMetres: header.unitMetres, stride: header.treadmill ? stride : nil)
        var lastAt = header.startedAt
        for line in text.split(separator: "\n").dropFirst() {
            guard let event = RunEvent(line: line) else { continue }
            track.apply(event)
            lastAt = max(lastAt, event.at)
        }
        self.header = header
        self.track = track
        self.lastAt = lastAt
    }
}
