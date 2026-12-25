import Foundation

// Finding a run's route among those a watch or another app recorded.
extension RunRoute {
    /// A route another app recorded: when, and which app.
    public struct Recorded: Sendable {
        public var app: String
        public var time: DateInterval

        public init(app: String, time: DateInterval) {
            self.app = app
            self.time = time
        }
    }

    /// The app has to have recorded this much of the run.
    static let coverage = 0.5
    /// A route that stays inside this many metres is a watch wandering indoors, not a way walked.
    static let leastAcross = 100.0

    /// Which of `recorded` make up the route of a run at `time`: every piece
    /// from the one app that covers most of it, in order. Two apps that
    /// recorded the same run would draw it twice.
    public static func pieces(of recorded: [Recorded], during time: DateInterval) -> [Int] {
        let covered = Dictionary(grouping: recorded.indices) { recorded[$0].app }.mapValues { pieces in
            (
                pieces: pieces,
                seconds: pieces.reduce(0) { $0 + (recorded[$1].time.intersection(with: time)?.duration ?? 0) }
            )
        }
        // By name when they tie, so the same app wins every time.
        let best = covered.max { ($0.value.seconds, $1.key) < ($1.value.seconds, $0.key) }?.value
        guard let best, time.duration > 0, best.seconds >= time.duration * coverage else { return [] }
        return best.pieces.filter { recorded[$0].time.intersects(time) }
            .sorted { recorded[$0].time.start < recorded[$1].time.start }
    }

    /// The route other apps' `lines` draw; nil when it went nowhere.
    public init?(recorded lines: [[RunTrack.Point]]) {
        self.init(lines: lines)
        guard bounds.across >= Self.leastAcross else { return nil }
    }
}
