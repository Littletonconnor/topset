import Contracts
import DesignSystem
import Friends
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

/// The run or walk under way. `RunKeeper` holds it above the cover, so putting
/// it away to use the rest of the app keeps it tracking: the bar above the tab
/// bar reads it.
@MainActor
@Observable
final class LiveRun {
    let walking: Bool
    let treadmill: Bool
    /// Nil while the 3-2-1 counts down.
    var tracker: RunTracker?
    var saved: RunEntry?
    var review: RunReview?
    var workout: Workout?

    init(walking: Bool, treadmill: Bool) {
        self.walking = walking
        self.treadmill = treadmill
    }
}

/// The live run or walk over everything: a 3-2-1, the live screen while it
/// runs, then the summary of the saved run. Ending one that went nowhere keeps nothing.
struct LiveRunCover: ViewModifier {
    let runs: RunKeeper
    /// On screen, rather than riding in the bar above the tab bar.
    @Binding var shown: Bool

    func body(content: Content) -> some View {
        content.fullScreenCover(isPresented: $shown) {
            if let live = runs.current {
                LiveRunFlow(runs: runs, run: live, onPutAway: { shown = false }) {
                    shown = false
                    runs.close()
                }
            }
        }
    }
}

private struct LiveRunFlow: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Athlete.createdAt) private var athletes: [Athlete]
    @Query private var friends: [FriendsState]
    let runs: RunKeeper
    let run: LiveRun
    let onPutAway: () -> Void
    let onClose: () -> Void

    var body: some View {
        Group {
            if let saved = run.saved {
                RunSummaryScreen(
                    entry: saved, review: run.review, onFix: run.treadmill ? { fix(to: $0) } : nil,
                    trail: AnyView(TrailAfterRun(metres: saved.metres)), onDone: onClose)
            } else if let tracker = run.tracker {
                live(tracker)
            } else {
                RunCountdown { runs.begin() }
            }
        }
        .pageWidth()
        .interactiveDismissDisabled()
    }

    /// Friends stand on the trail with the lifter only while the lifter shows them their days.
    private var hasTrail: Bool { friends.first.map { $0.hasFriends && $0.sharing.days } ?? false }

    private func live(_ tracker: RunTracker) -> some View {
        let metres = tracker.track.metres
        return LiveRunScreen(
            track: tracker.track, walking: tracker.walking, treadmill: tracker.treadmill,
            locationDenied: tracker.locationDenied,
            zones: HeartZones(birthYear: athletes.first?.birthYear, now: .now), onPause: { tracker.pause() },
            onResume: { tracker.resume() }, onEnd: { end() },
            onDiscard: {
                runs.discard()
                onClose()
            },
            onDistance: tracker.treadmill ? { tracker.setDistance($0) } : nil,
            onPutAway: RunAccessoryBar.available ? onPutAway : nil,
            trail: hasTrail ? { AnyView(LiveTrail(metres: metres, covered: $0)) } : nil,
            cheers: AnyView(CheerOnTheWay(metres: metres)))
    }

    private func end() {
        guard let (entry, workout) = runs.finish() else {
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
        run.tracker?.correct(to: metres)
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
