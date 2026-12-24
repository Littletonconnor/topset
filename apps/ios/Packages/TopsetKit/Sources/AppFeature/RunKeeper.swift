import Activities
import DesignSystem
import Foundation
import Health
import Logging
import Observation
import Store
import SwiftData
import Training

/// Holds the run, class or other cardio under way for the whole app, above every screen:
/// starts it, brings back one the app closed on, and keeps the Lock Screen
/// and the spoken mile times in step with it. Made by `AppScene`, because iOS
/// can relaunch Topset in the background, with no screen, to go on tracking.
@MainActor
@Observable
final class RunKeeper {
    /// What is under way, from its 3-2-1 until its summary closes.
    private(set) var current: LiveRun?
    /// A run came back after the app closed on it; the tabs open it once.
    var cameBack = false

    @ObservationIgnored private let container: ModelContainer
    @ObservationIgnored private let journal: RunJournalFile
    @ObservationIgnored private var reopening: Task<Void, Never>?
    /// Miles (or km) already said, or done before the app closed.
    @ObservationIgnored private var saidSplits = 0

    init(container: ModelContainer, journal: RunJournalFile = RunJournalFile()) {
        self.container = container
        self.journal = journal
        LiveRunActions.shared.setPaused = { [weak self] paused in await self?.setPaused(paused) }
    }

    /// The live screen for a new run; one at a time.
    func open(_ start: RunStart) {
        guard current == nil, reopening == nil else { return }
        current = LiveRun(activity: start.activity)
    }

    /// The 3-2-1 is over: tracking starts.
    func begin() {
        guard let current, current.tracker == nil else { return }
        let tracker = RunTracker(activity: current.activity, journal: journal)
        follow(tracker)
        current.tracker = tracker
        tracker.start()
        changed(tracker)
    }

    /// Brings back a run the app closed on. Called at launch, and each time
    /// the app is opened in case the phone was still locked then; with no run
    /// left in progress it costs one look at the disk.
    func reopen() {
        guard current == nil, reopening == nil else { return }
        guard journal.exists else {
            RunActivity.end()
            return
        }
        reopening = Task {
            defer { reopening = nil }
            // Saved in the moment before the app closed: only its record was left.
            if let header = journal.header(), RunQuery.hasRun(startedAt: header.startedAt, in: container.mainContext) {
                journal.remove()
            }
            guard let tracker = await RunTracker.reopen(journal) else {
                RunActivity.end()
                return
            }
            // Signed out or deleted meanwhile.
            guard !Task.isCancelled else {
                tracker.discard()
                return
            }
            follow(tracker)
            let run = LiveRun(activity: tracker.activity)
            run.tracker = tracker
            current = run
            cameBack = true
            changed(tracker)
        }
    }

    /// Ends the run and saves it. Nil when there was nothing to save, or the
    /// log refused it: then its record stays, and the next launch offers it again.
    func finish() -> (entry: RunEntry, workout: Workout)? {
        guard let tracker = current?.tracker else { return nil }
        RunActivity.end()
        guard let entry = tracker.finish() else { return nil }
        guard let workout = WorkoutLog(context: container.mainContext).logRun(entry) else {
            // Only a cardio exercise missing from the catalog gets here: finish checked the distance and time.
            Diagnostics.report(RunNotSaved(), area: "health.run_save")
            return nil
        }
        tracker.saved()
        return (entry, workout)
    }

    /// Ends the run and keeps nothing.
    func discard() {
        reopening?.cancel()
        current?.tracker?.discard()
        journal.remove()
        RunActivity.end()
        close()
    }

    /// The summary closed, or there is nothing to show.
    func close() {
        current = nil
        cameBack = false
    }

    private func setPaused(_ paused: Bool) async {
        // The button may have launched the app: the run comes back first.
        await reopening?.value
        guard let tracker = current?.tracker, current?.saved == nil else {
            RunActivity.end()
            return
        }
        if paused { tracker.pause() } else { tracker.resume() }
    }

    private func follow(_ tracker: RunTracker) {
        saidSplits = tracker.track.splitsDone
        tracker.zones = HeartZones(
            birthYear: Profile(context: container.mainContext).current()?.birthYear, now: .now)
        tracker.onChange = { [weak self] in self?.changed($0) }
    }

    private func changed(_ tracker: RunTracker) {
        RunActivity.sync(tracker.track, activity: tracker.activity)
        // A bike does a mile every few minutes: only runs and walks hear their time.
        if tracker.activity.isOnFoot { saySplit(tracker.track) }
    }

    /// "Mile 3. 8 minutes, 52 seconds." as each one is done.
    private func saySplit(_ track: RunTrack) {
        let done = track.splitsDone - saidSplits
        guard done > 0, let seconds = track.lastSplitSeconds else { return }
        saidSplits = track.splitsDone
        // Several at once is a treadmill catching up after a while away: old news.
        guard done == 1 else { return }
        let sounds = Profile(context: container.mainContext).current()?.preferences?.sounds ?? true
        guard sounds, RunVoice.isOn() else { return }
        let unit: RunUnit = track.unitMetres == RunUnit.km.metres ? .km : .mi
        CuePlayer.shared.say(
            SplitWords.spoken(split: track.splitsDone, seconds: seconds, total: track.seconds(at: .now), unit: unit))
        Diagnostics.note("split spoken", area: "health")
    }
}
