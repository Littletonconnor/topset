import CoreLocation
import Foundation
import Store
import Training

// A run, class or other cardio the app closed on.
extension RunTracker {
    /// Away for less than this, the next fix joins straight on; the pedometer lags by a few seconds.
    private static let blink = 20.0

    /// What was left in progress, tracking again as if the app had
    /// never closed: the clock counts the time away, and the steps the phone
    /// counted meanwhile fill the distance. Away for long without moving, it
    /// comes back paused where it was last tracked, for the lifter to end or
    /// resume. A class or a ride has no steps: under a few hours it is taken
    /// to have kept going. Nil when there is nothing to bring back.
    public static func reopen(_ journal: RunJournalFile) async -> RunTracker? {
        guard journal.exists, let text = journal.text() else { return nil }
        guard let header = RunJournal.Header(text) else {
            Diagnostics.report(RunJournalUnreadable(), area: "health.run_journal_header")
            journal.remove()
            return nil
        }
        let stride = header.activity.isTreadmill ? StepCounter.stride(walking: header.activity.isWalk) : nil
        // Two hours of running is thousands of lines: played back off the main thread.
        let replay = Task.detached(priority: .userInitiated) { RunJournal(text, stride: stride) }
        // Launched in the background, iOS wants both asked for again at once.
        let outside = header.activity.measure == .gps
        let background = outside ? CLBackgroundActivitySession() : nil
        let service = outside ? CLServiceSession(authorization: .whenInUse) : nil
        guard let saved = await replay.value else { return nil }
        let tracker = RunTracker(saved, journal: journal)
        tracker.background = background
        tracker.service = service
        await tracker.catchUp(since: saved.lastAt)
        tracker.start(reopening: true)
        return tracker
    }

    /// Accounts for the time since the last reading.
    private func catchUp(since lastAt: Date) async {
        let now = Date.now
        let away = max(0, now.timeIntervalSince(lastAt))
        guard !track.isPaused, away > Self.blink else { return }
        let walked = activity.isOnFoot ? await stepCounter.taken(from: lastAt, to: now) : nil
        let going = activity.keptGoing(away: away, steps: walked?.steps)
        if going {
            let metres = walked.map {
                StepCounter.stride(walking: activity.isWalk).metres(
                    steps: $0.steps, seconds: away, phoneMetres: $0.metres)
            }
            record(.reopened(metres: metres, at: now))
        } else {
            record(.pause(lastAt))
        }
        Diagnostics.note(
            "run reopened", area: "health",
            ["away_seconds": .int(Int(away)), "kept_going": .bool(going), "counted": .bool(walked != nil)])
    }
}

/// A run in progress whose first line can't be read.
nonisolated struct RunJournalUnreadable: Error {}
