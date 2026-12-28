import DesignSystem
import Store
import SwiftUI
import Training

/// The lift you're on, filling the live workout under the strip: its name
/// alone, then its sets, warm-ups first: each folded to a line but the one
/// you're on, which opens into a card with big fields and the check. The set
/// card already names the set and the fields hold the reps and RPE, so
/// nothing repeats them under the name. The ⋯ beside the name holds
/// everything else, Why this weight included.
struct LiftPage: View {
    let entry: WorkoutProgress.Entry
    /// On max day, the lift's attempts so far; nil on any other.
    var attempts: MaxDayRun.Lift?
    /// Where Topset stands on the lift; nil when it isn't known yet.
    var calibration: CalibrationState?
    let menu: ExerciseMenu
    /// "Remove Bench Press?", on the ⋯ that asked, so iOS draws it from there.
    let removeDialog: RemoveExerciseDialog
    let actions: Actions
    /// The note pinned to this exercise, shown under the name every workout; tap to edit.
    var pinned: Pinned?

    struct Pinned {
        let text: String
        let edit: () -> Void
    }

    /// What the page can ask the workout for.
    struct Actions {
        let sets: SetActions
        let addSet: () -> Void
        /// The set the keypad types into, and what it holds.
        let typing: SetTyping?
        /// True when a set takes an RPE: a working set, as the effort setting asks.
        let takesRPE: (WorkoutSet) -> Bool
        /// The hold timer, while it runs on one of the page's sets.
        var hold: HoldTimer?
        /// The lift whose new-best band shows, for four seconds after its record set.
        var newBestBand: String?
        /// "Each side of a 45 lb bar: 45 + 25", for a barbell set as planned.
        var plates: (WorkoutSet) -> String? = { _ in nil }
        /// Heavier sets offered under the open set, after one well past its reps.
        var heavier: (WorkoutSet) -> HeavierRow? = { _ in nil }
        /// The lifter's gym, for the plates in the lift's picture.
        var gym: GymInput = WeightUnit.current.standardGym
        /// A superset's lift's best set today, when it beats every earlier session.
        var best: (WorkoutExercise) -> (best: LiveBest, setID: String)? = { _ in nil }

        /// True when a set was logged without the RPE it takes: its line keeps
        /// a blue RPE button until one is added, so a skipped RPE stays in sight.
        func asksRPE(_ set: WorkoutSet) -> Bool {
            set.isLogged && set.rpe == nil && takesRPE(set)
        }
    }

    var exercise: WorkoutExercise { entry.exercise }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            header
            if let attempts, entry.next?.type != .warmup {
                AttemptSets(exercise: exercise, lift: attempts, actions: actions)
            } else {
                ExerciseSets(
                    exercise: exercise, isCalibrating: calibration != nil, actions: actions)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var header: some View {
        HStack(alignment: .titleMiddle, spacing: Space.s3) {
            VStack(alignment: .leading, spacing: 2) {
                Text(exercise.name)
                    .font(.topsetTitle1)
                    .foregroundStyle(Palette.ink)
                    .maxLines(2)
                    .accessibilityAddTraits(.isHeader)
                if let pinned { Self.pinnedLine(pinned) }
            }
            .titleMiddle(.title1)
            Spacer(minLength: 0)
            MoreMenu("More for \(exercise.name)", placement: .inline) { menu }
                .practiceRing(.liftMenu)
                .modifier(removeDialog)
        }
        .padding(.leading, Space.s1)
    }

    /// "Hooks on 9. Close grip." in grey with a pin, under the name. The
    /// superset card draws it under each lift's name too.
    static func pinnedLine(_ pinned: Pinned) -> some View {
        Button(action: pinned.edit) {
            HStack(alignment: .firstTextBaseline, spacing: Space.s1) {
                Image(systemName: "pin").font(.topsetFootnote).foregroundStyle(Palette.ink3)
                Text(verbatim: pinned.text).multilineTextAlignment(.leading).maxLines(2)
            }
            .font(.topsetCallout)
            .foregroundStyle(Palette.ink2)
            .padding(.top, Space.s1)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text("Note for every workout: \(pinned.text)"))
        .accessibilityHint(Text("Edit note"))
    }
}
