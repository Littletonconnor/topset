import DesignSystem
import Store
import SwiftUI
import Training

/// Type the set you did. Weight, reps and RPE side by side, the field you
/// tapped ringed in blue; under them, one line of help (plates, last time)
/// and chips with real numbers to tap. The keypad's Next moves weight →
/// reps → RPE; on RPE the digits give way to five big keys. Log says what it
/// logs. No minus and plus buttons; 240 is three taps.
struct SetEntrySheet: View {
    struct Context {
        let set: WorkoutSet
        let label: String
        /// "Target 4–6 reps @ 7–8".
        let target: String?
        /// This same set last time: weight and reps.
        let lastTime: (loadLb: Double?, reps: Int?)?
        /// The set before this one in the same exercise, for its chip.
        let previous: (label: String, loadLb: Double?, reps: Int?)?
        let asksRPE: Bool
        /// The gym's bar and plates, for the plate line under a barbell weight.
        let gym: GymInput?
    }

    let context: Context
    let onCommit: (_ loadLb: Double?, _ reps: Int?, _ rpe: Double?) -> Void

    @Environment(\.dismiss) private var dismiss
    @State var entry: SetEntry
    @State var taps = 0
    /// The content's height, so the sheet is exactly as tall as the keypad needs.
    @State private var height: CGFloat = 640
    let loadsWeight: Bool
    /// False on a bodyweight lift's added weight, which can stay blank.
    let needsWeight: Bool
    let timed: Bool
    let planned: Double?

    init(_ context: Context, field: SetEntry.Field = .weight, onCommit: @escaping (Double?, Int?, Double?) -> Void) {
        self.context = context
        self.onCommit = onCommit
        loadsWeight = Self.loadsWeight(context.set)
        needsWeight = Self.needsWeight(context.set)
        timed = context.set.exercise.flatMap { Catalog.exercise($0.exerciseID) }?.tracking == .time
        planned = context.set.loadLb
        _entry = State(
            initialValue: SetEntry(
                loadLb: context.set.loadLb, reps: context.set.reps, rpe: context.set.rpe,
                field: Self.opening(field, loadsWeight: loadsWeight, asksRPE: context.asksRPE), timed: timed))
    }

    var body: some View {
        VStack(spacing: Space.s3) {
            header
            fields
            hint
            if entry.field == .rpe {
                rpeKeys
                HStack(spacing: Space.s2) {
                    // Both log the set, so both wait for a weight on a lift that needs one.
                    capsule(Text("No RPE")) {
                        entry.clear()
                        commit()
                    }
                    .disabled(!canLog)
                    .opacity(canLog ? 1 : 0.5)
                    capsule(Label(logTitle, glyph: "checkmark"), prominent: true, action: commit)
                        .layoutPriority(1)
                        .disabled(!canLog)
                        .opacity(canLog ? 1 : 0.5)
                }
            } else {
                chips
                keypad
            }
        }
        .padding(.horizontal, Space.s3)
        .padding(.top, Space.s5)
        .padding(.bottom, Space.s2)
        // A keypad of fixed keys, like the Phone app's: past this size its
        // labels no longer fit the keys. The numbers are already large.
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .sensoryFeedback(.impact(weight: .light), trigger: taps)
        .onGeometryChange(for: CGFloat.self) {
            $0.size.height
        } action: {
            height = $0
        }
        .presentationDetents([.height(height)])
        .presentationDragIndicator(.visible)
        .presentationBackground(Palette.surface2)
        .motion(.tap, value: entry.field)
    }

    private var header: some View {
        HStack(spacing: Space.s3) {
            if let id = context.set.exercise?.exerciseID { ExerciseIcon(id, size: 36) }
            VStack(alignment: .leading, spacing: 0) {
                Text(verbatim: title).font(.topsetHeadline).foregroundStyle(Palette.ink).lineLimit(2)
                if let target = context.target {
                    Text(verbatim: target).font(.topsetFootnote).monospacedDigit().foregroundStyle(Palette.ink2)
                        .lineLimit(2)
                }
            }
            Spacer(minLength: Space.s2)
            Button("Close", glyph: "xmark") { dismiss() }
                .labelStyle(.iconOnly)
                .font(.callout.weight(.bold))
                .foregroundStyle(Palette.ink2)
                .frame(width: 32, height: 32)
                .background(Palette.fillControl, in: .circle)
                .frame(width: HitTarget.min, height: HitTarget.min)
                .buttonStyle(.plain)
        }
        .padding(.horizontal, Space.s1)
    }

    private var fields: some View {
        HStack(spacing: Space.s2) {
            if loadsWeight {
                EntryField(
                    title: needsWeight ? "Weight" : "Added", text: entry.weight, unit: WeightUnit.current.symbol,
                    range: nil,
                    focused: entry.field == .weight
                ) { entry.focus(.weight) }
            }
            EntryField(
                title: timed ? "Seconds" : "Reps", text: entry.reps, unit: nil, range: repRange,
                focused: entry.field == .reps
            ) { entry.focus(.reps) }
            if context.asksRPE {
                EntryField(title: "RPE", text: entry.rpeText, unit: nil, range: rpeRange, focused: entry.field == .rpe)
                {
                    entry.focus(.rpe)
                }
            }
        }
    }

    func commit() {
        guard canLog else { return }
        onCommit(
            loadsWeight ? entry.loadLb : context.set.loadLb,
            entry.repCount,
            context.asksRPE ? entry.rpe : context.set.rpe)
        dismiss()
    }
}

extension SetEntrySheet {
    /// The field the keypad opens on: the one tapped, unless the set has no
    /// weight (then reps) or takes no RPE, as on a warm-up (then reps).
    static func opening(_ field: SetEntry.Field, loadsWeight: Bool, asksRPE: Bool) -> SetEntry.Field {
        switch field {
        case .weight: loadsWeight ? .weight : .reps
        case .rpe: asksRPE ? .rpe : .reps
        case .reps: .reps
        }
    }

    /// False for sets counted in reps or seconds alone, such as pull-ups or a
    /// plank; true for a pull-up with weight added.
    static func loadsWeight(_ set: WorkoutSet) -> Bool {
        set.exercise.map { $0.loadMode != .repsOnly } ?? true
    }

    /// True when the set can't log without a weight: a bodyweight lift's
    /// added weight can stay blank.
    static func needsWeight(_ set: WorkoutSet) -> Bool {
        set.exercise.map { $0.loadMode == .weight } ?? true
    }

    /// "Target 4–6 reps @ 7–8", from the plan the exercise started with.
    static func target(_ exercise: WorkoutExercise) -> String? {
        ExerciseReadout.target(reps: exercise.repRange, rpe: exercise.rpeRange)
    }
}
