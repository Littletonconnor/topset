import DesignSystem
import Health
import Logging
import Store
import SwiftData
import SwiftUI
import Training

/// A tracked run the log refused to save.
nonisolated struct RunNotSaved: Error {}

/// A run or walk to start, from Programs › Run or walk.
struct RunStart: Identifiable, Hashable {
    let id = UUID()
    let walking: Bool
    let treadmill: Bool
}

/// The run or walk under way, kept above the cover so putting it away to use
/// the rest of the app keeps it tracking: the bar above the tab bar reads it.
@MainActor
@Observable
final class LiveRun {
    let walking: Bool
    let treadmill: Bool
    /// Nil while the 3-2-1 counts down.
    private(set) var tracker: RunTracker?
    var saved: RunEntry?
    var review: RunReview?
    var workout: Workout?

    init(_ start: RunStart) {
        walking = start.walking
        treadmill = start.treadmill
    }

    func begin() {
        guard tracker == nil else { return }
        let tracker = RunTracker(walking: walking, treadmill: treadmill)
        self.tracker = tracker
        tracker.start()
    }
}

/// The live run or walk over everything: a 3-2-1, the live screen while it
/// runs, then the summary of the saved run. Ending one that went nowhere keeps nothing.
struct LiveRunCover: ViewModifier {
    @Binding var run: LiveRun?
    /// On screen, rather than riding in the bar above the tab bar.
    @Binding var shown: Bool

    func body(content: Content) -> some View {
        content.fullScreenCover(isPresented: $shown) {
            if let live = run {
                LiveRunFlow(run: live, onPutAway: { shown = false }) {
                    shown = false
                    run = nil
                }
            }
        }
    }
}

private struct LiveRunFlow: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Athlete.createdAt) private var athletes: [Athlete]
    let run: LiveRun
    let onPutAway: () -> Void
    let onClose: () -> Void

    var body: some View {
        Group {
            if let saved = run.saved {
                RunSummaryScreen(
                    entry: saved, steps: run.walking || run.treadmill ? run.tracker?.track.steps : nil,
                    review: run.review, onFix: run.treadmill ? { fix(to: $0) } : nil, onDone: onClose)
            } else if let tracker = run.tracker {
                live(tracker)
            } else {
                RunCountdown { run.begin() }
            }
        }
        .interactiveDismissDisabled()
    }

    private func live(_ tracker: RunTracker) -> some View {
        LiveRunScreen(
            track: tracker.track, walking: tracker.walking, treadmill: tracker.treadmill,
            locationDenied: tracker.locationDenied,
            zones: HeartZones(birthYear: athletes.first?.birthYear, now: .now), onPause: { tracker.pause() },
            onResume: { tracker.resume() }, onEnd: { end(tracker) },
            onDiscard: {
                tracker.discard()
                onClose()
            },
            onPutAway: RunAccessoryBar.available ? onPutAway : nil)
    }

    private func end(_ tracker: RunTracker) {
        guard let entry = tracker.finish() else {
            onClose()
            return
        }
        guard let workout = WorkoutLog(context: context).logRun(entry) else {
            // Only a run exercise missing from the catalog gets here: finish checked the distance and time.
            Diagnostics.report(RunNotSaved(), area: "health.run_save")
            onClose()
            return
        }
        run.workout = workout
        run.review = Self.review(of: workout.id, kind: entry.exerciseID, in: context)
        run.saved = entry
    }

    /// The treadmill's display replaces the distance from steps, and the stride learns from it.
    private func fix(to metres: Double) {
        guard var entry = run.saved, let set = run.workout?.orderedExercises.first?.orderedSets.first else { return }
        run.tracker?.correct(to: metres, seconds: entry.seconds)
        WorkoutLog(context: context).measure(set, durationS: set.durationS, distanceM: metres)
        entry.metres = metres
        run.saved = entry
        if let workout = run.workout {
            run.review = Self.review(of: workout.id, kind: entry.exerciseID, in: context)
        }
        Diagnostics.note("treadmill distance fixed", area: "health")
    }

    /// The saved run against the earlier ones of the same kind (outdoor run, treadmill walk, …).
    private static func review(of workoutID: String, kind: String, in context: ModelContext) -> RunReview? {
        let runs = RunQuery.runs(in: context, walks: RunExercises.isWalk(kind))
        guard let run = runs.first(where: { $0.workoutID == workoutID }) else { return nil }
        let earlier = runs.filter { $0.exerciseID == kind && $0.workoutID != workoutID }
        return RunReview(
            run: run.input, bpm: run.avgBpm, earlier: earlier.map { (run: $0.input, bpm: $0.avgBpm) },
            unit: RunUnit(.current))
    }
}
