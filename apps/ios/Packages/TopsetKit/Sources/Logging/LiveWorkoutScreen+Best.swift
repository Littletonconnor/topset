import DesignSystem
import Store
import SwiftUI
import Training

/// The new-best moment: a set that beats every earlier session of its lift
/// rings gold with the Record tag, a band under it says what it beat while
/// the Stack bars light, and three rising taps and notes play. It never
/// blocks the next set, and each lift plays it once a workout.
extension LiveWorkoutScreen {
    /// What logging `set` plays: a tap, a finished lift, or a new best.
    func cueAfterLogging(_ set: WorkoutSet, endsLift: Bool) -> Cue {
        let plain: Cue = endsLift ? .liftDone : .setLogged
        guard let exercise = set.exercise, set.type != .warmup,
            let found = exercise.liveBest(
                previousBestLb: ExerciseStatsQuery.stats(for: exercise.exerciseID, in: context)?.bestE1RMLb,
                isCalibrating: calibrating[exercise.exerciseID] != nil),
            found.setID == set.id, !found.best.isQuiet
        else { return plain }
        guard celebrated[exercise.exerciseID] == nil else {
            celebrated[exercise.exerciseID] = set.id
            return .bestMoved
        }
        celebrated[exercise.exerciseID] = set.id
        Motion.animate(.enter) { newBestBand = exercise.id }
        AccessibilityNotification.Announcement(RecordText.spoken(found.best)).post()
        return .newBest
    }

    /// Settles the band into the row's tag four seconds after the best.
    func followNewBest() async {
        guard newBestBand != nil else { return }
        try? await Task.sleep(for: .seconds(4))
        guard !Task.isCancelled else { return }
        Motion.animate(.exit) { newBestBand = nil }
    }
}

/// Under the record set for four seconds: the Stack bars light gold from the
/// top in step with the haptic's taps, beside what the set beat.
struct NewBestBand: View {
    let best: LiveBest

    var body: some View {
        HStack(spacing: Space.s3) {
            StackBars(size: 24, tint: Palette.record)
                .padding(Space.s2)
                .background(Palette.surface1, in: .rect(cornerRadius: Radius.sm))
            VStack(alignment: .leading, spacing: 2) {
                Text("New best").font(.topsetHeadline).foregroundStyle(Palette.record)
                Text(verbatim: RecordText.detail(best))
                    .font(.topsetFootnote).monospacedDigit().foregroundStyle(Palette.ink)
            }
            Spacer(minLength: 0)
        }
        .padding(Space.s3)
        .background(Palette.record.opacity(0.14), in: .rect(cornerRadius: Radius.md))
        .accessibilityElement(children: .combine)
    }
}
