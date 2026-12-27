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

/// What to start, from the Cardio sheet.
struct RunStart: Identifiable, Hashable {
    let id = UUID()
    let activity: CardioActivity
}

/// The run, class or other cardio under way. `RunKeeper` holds it above the cover, so putting
/// it away to use the rest of the app keeps it tracking: the bar above the tab
/// bar reads it.
@MainActor
@Observable
final class LiveRun {
    let activity: CardioActivity
    /// Nil while the 3-2-1 counts down.
    var tracker: RunTracker?
    var saved: RunEntry?
    /// The way it went, made once as it ends so the summary opens with its map.
    var route: RouteOnMap?
    var review: RunReview?
    /// How a row or a ride compares with the last few, which have no mile time or records.
    var cardioReview: CardioReview?
    var workout: Workout?

    init(activity: CardioActivity) {
        self.activity = activity
    }

    /// The lifter can type its distance once it ends: a treadmill's or a rower's display says.
    var takesDistance: Bool { activity.isTreadmill || activity.typedDistance != nil }
}

/// The live run, class or other cardio over everything: a 3-2-1, the live screen while it
/// runs, then the summary of the saved run. Ending one that went nowhere keeps nothing.
struct LiveRunCover: ViewModifier {
    let runs: RunKeeper
    /// On screen, rather than riding in the bar above the tab bar.
    @Binding var shown: Bool
    let onDismiss: () -> Void

    func body(content: Content) -> some View {
        content.fullScreenCover(isPresented: $shown, onDismiss: onDismiss) {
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
                    entry: saved, route: run.route, review: run.review, cardioReview: run.cardioReview,
                    onFix: run.takesDistance ? { fix(to: $0) } : nil,
                    onEffort: run.activity.isOnFoot ? nil : { setEffort($0) },
                    trail: run.activity.isOnFoot ? AnyView(TrailAfterRun(metres: saved.metres)) : nil,
                    onDone: onClose)
            } else if let tracker = run.tracker {
                live(tracker)
            } else {
                RunCountdown(activity: run.activity) { runs.begin() }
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
            track: tracker.track, activity: tracker.activity,
            locationDenied: tracker.locationDenied,
            zones: HeartZones(birthYear: athletes.first?.birthYear, now: .now), onPause: { tracker.pause() },
            onResume: { tracker.resume() }, onEnd: { end() },
            onDiscard: {
                runs.discard()
                onClose()
            },
            treadmill: tracker.activity.isTreadmill
                ? TreadmillEdits(onDistance: { tracker.setDistance($0) }, onSpeed: { tracker.setSpeed($0) }) : nil,
            onPutAway: RunAccessoryBar.available ? onPutAway : nil,
            trail: hasTrail ? { AnyView(LiveTrail(metres: metres, covered: $0)) } : nil)
    }

    private func end() {
        guard let (entry, workout) = runs.finish() else {
            onClose()
            return
        }
        run.workout = workout
        run.route = entry.route.map(RouteOnMap.init)
        compare(entry, in: workout)
        run.saved = entry
    }

    /// The display's distance replaces the one from steps, whose stride learns from it, or adds a rower's.
    private func fix(to metres: Double) {
        guard var entry = run.saved, let set = run.workout?.orderedExercises.first?.orderedSets.first else { return }
        if run.activity.isTreadmill { run.tracker?.correct(to: metres) }
        WorkoutLog(context: context).measure(set, durationS: set.durationS, distanceM: metres)
        entry.metres = metres
        run.saved = entry
        if let workout = run.workout { compare(entry, in: workout) }
        Diagnostics.note("cardio distance typed", area: "health", ["kind": .name(run.activity.rawValue)])
    }

    private func setEffort(_ effort: CardioEffort?) {
        guard var entry = run.saved, let workout = run.workout else { return }
        WorkoutLog(context: context).setEffort(effort, on: workout, exerciseID: entry.exerciseID)
        var detail = entry.detail ?? RunDetailRecord(avgBpm: nil, maxBpm: nil, elevationGainM: nil, splits: [])
        detail.effort = effort?.rawValue
        entry.detail = detail
        run.saved = entry
    }

    /// Reads it against the lifter's earlier ones of the same kind.
    private func compare(_ entry: RunEntry, in workout: Workout) {
        if run.activity.isOnFoot {
            run.review = Self.review(of: workout.id, kind: entry.exerciseID, in: context)
        } else {
            let (workoutID, container) = (workout.id, context.container)
            Task { await compareCardio(entry, workoutID: workoutID, from: container) }
        }
    }

    /// Reads the earlier ones off the main actor: the page shows at once, and how this one compares joins it.
    private func compareCardio(_ entry: RunEntry, workoutID: String, from container: ModelContainer) async {
        let earlier = await RunQuery.loadCardio(of: entry.exerciseID, from: container)
            .filter { $0.workoutID != workoutID }
        // A distance typed meanwhile has its own comparison on the way.
        guard run.saved?.metres == entry.metres else { return }
        run.cardioReview = CardioReview(
            metres: entry.metres, seconds: entry.seconds,
            earlier: earlier.map { (metres: $0.metres, seconds: $0.seconds ?? 0) })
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
