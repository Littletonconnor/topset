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

/// The live run or walk over everything: the live screen while it runs, then
/// the summary of the saved run. Ending one that went nowhere keeps nothing.
struct LiveRunCover: ViewModifier {
    @Binding var start: RunStart?

    func body(content: Content) -> some View {
        content.fullScreenCover(item: $start) { start in
            LiveRunFlow(start: start) { self.start = nil }
        }
    }
}

private struct LiveRunFlow: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Athlete.createdAt) private var athletes: [Athlete]
    @State private var tracker: RunTracker
    @State private var saved: RunEntry?
    @State private var review: RunReview?
    let onClose: () -> Void

    init(start: RunStart, onClose: @escaping () -> Void) {
        _tracker = State(initialValue: RunTracker(walking: start.walking, treadmill: start.treadmill))
        self.onClose = onClose
    }

    var body: some View {
        Group {
            if let saved {
                RunSummaryScreen(entry: saved, review: review, onDone: onClose)
            } else {
                LiveRunScreen(
                    track: tracker.track, walking: tracker.walking, treadmill: tracker.treadmill,
                    locationDenied: tracker.locationDenied,
                    zones: HeartZones(birthYear: athletes.first?.birthYear, now: .now), onPause: { tracker.pause() },
                    onResume: { tracker.resume() }, onEnd: { end(typedMetres: $0) },
                    onDiscard: {
                        tracker.discard()
                        onClose()
                    })
            }
        }
        .onAppear { tracker.start() }
        .interactiveDismissDisabled()
    }

    private func end(typedMetres: Double?) {
        guard let entry = tracker.finish(typedMetres: typedMetres) else {
            onClose()
            return
        }
        guard let workout = WorkoutLog(context: context).logRun(entry) else {
            // Only a run exercise missing from the catalog gets here: finish checked the distance and time.
            Diagnostics.report(RunNotSaved(), area: "health.run_save")
            onClose()
            return
        }
        review = Self.review(of: workout.id, kind: entry.exerciseID, in: context)
        saved = entry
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
