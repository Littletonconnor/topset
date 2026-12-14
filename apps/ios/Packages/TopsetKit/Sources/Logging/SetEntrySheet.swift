import DesignSystem
import Store
import SwiftUI
import Training

/// Type the set you did. The set's numbers side by side (weight and reps,
/// a hold's time, a carry's weight and distance, a piece's distance and
/// time), then RPE, the field you tapped ringed in blue; under them, one
/// line of help (plates, last time) and chips with real numbers to tap. The
/// keypad's Next moves along the fields; on RPE the digits give way to five
/// big keys. Log says what it logs. No minus and plus buttons; 240 is three
/// taps, and 1 3 0 is 1:30.
struct SetEntrySheet: View {
    struct Context {
        let set: WorkoutSet
        let label: String
        /// "Target 4–6 reps @ 7–8".
        let target: String?
        /// This same set last time.
        let lastTime: SetInput?
        /// The set before this one in the same exercise, for its chip.
        let previous: (label: String, set: SetInput)?
        /// The numbers this set logs, in order.
        let columns: SetColumns
        let asksRPE: Bool
        /// The gym's bar and plates, for the plate line under a barbell weight.
        let gym: GymInput?
    }

    let context: Context
    let onCommit: (SetEntry.Values) -> Void

    @Environment(\.dismiss) private var dismiss
    @State var entry: SetEntry
    @State var taps = 0
    /// The content's height, so the sheet is exactly as tall as the keypad needs.
    @State private var height: CGFloat = 640
    let loadsWeight: Bool
    /// False on a bodyweight lift's added weight, which can stay blank.
    let needsWeight: Bool
    let planned: Double?

    init(_ context: Context, field: SetEntry.Field = .weight, onCommit: @escaping (SetEntry.Values) -> Void) {
        self.context = context
        self.onCommit = onCommit
        loadsWeight = context.columns.hasLoad
        needsWeight = Self.needsWeight(context.set)
        planned = context.set.loadLb
        let fields = context.columns.columns.map(SetEntry.Field.init)
        _entry = State(
            initialValue: SetEntry(
                context.set.input, columns: context.columns,
                field: Self.opening(field, fields: fields, asksRPE: context.asksRPE)))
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
            ForEach(context.columns.columns, id: \.self) { column in
                let field = SetEntry.Field(column)
                EntryField(
                    title: name(of: field), text: text(of: field), unit: unit(of: column), range: range(of: field),
                    focused: entry.field == field
                ) { entry.focus(field) }
            }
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
            SetEntry.Values(
                loadLb: loadsWeight ? entry.loadLb : context.set.loadLb,
                reps: context.columns.columns.contains(.reps) ? entry.repCount : nil,
                durationS: context.columns.hasTime ? entry.durationS : nil,
                distanceM: context.columns.hasDistance ? entry.distanceM : nil,
                rpe: context.asksRPE ? entry.rpe : context.set.rpe))
        dismiss()
    }
}

extension SetEntrySheet {
    /// The field the keypad opens on: the one tapped, when the set has it;
    /// RPE only when the set takes one (not on a warm-up). Otherwise the
    /// set's first number that isn't the weight: reps, time or distance.
    static func opening(_ field: SetEntry.Field, fields: [SetEntry.Field], asksRPE: Bool) -> SetEntry.Field {
        let measure = fields.last ?? .reps
        if field == .rpe { return asksRPE ? .rpe : measure }
        if fields.contains(field) { return field }
        return fields.first { $0 != .weight } ?? measure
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
