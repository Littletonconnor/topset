import DesignSystem
import Store
import SwiftUI
import Training

/// Type the set you did: weight and reps side by side, a keypad under them,
/// RPE one tap, and one button that saves and logs. No minus and plus
/// buttons; 240 is three taps. Opens on the field the lifter tapped.
struct SetEntrySheet: View {
    struct Context {
        let set: WorkoutSet
        let label: String
        /// "Target 4–6 reps".
        let target: String?
        /// "Last time 230 × 6 @ 8".
        let lastTime: String?
        /// The set before this one in the same exercise, for "Same as set 1".
        let previous: (label: String, loadLb: Double?, reps: Int?)?
        let asksRPE: Bool
        /// The gym's bar and plates, for the plate line under a barbell weight.
        let gym: GymInput?
    }

    let context: Context
    let onCommit: (_ loadLb: Double?, _ reps: Int?, _ rpe: Double?) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var entry: SetEntry
    /// The content's height, so the sheet is exactly as tall as the keypad needs.
    @State private var height: CGFloat = 640
    private let loadsWeight: Bool
    private let timed: Bool

    init(_ context: Context, field: SetEntry.Field = .weight, onCommit: @escaping (Double?, Int?, Double?) -> Void) {
        self.context = context
        self.onCommit = onCommit
        loadsWeight = Self.loadsWeight(context.set)
        timed = context.set.exercise.flatMap { Catalog.exercise($0.exerciseID) }?.tracking == .time
        _entry = State(
            initialValue: SetEntry(
                loadLb: context.set.loadLb, reps: context.set.reps, rpe: context.set.rpe,
                field: Self.opening(field, loadsWeight: loadsWeight, asksRPE: context.asksRPE), timed: timed))
    }

    var body: some View {
        VStack(spacing: Space.s3) {
            header
            fields
            if let plates { Text(verbatim: plates).font(.topsetFootnote).foregroundStyle(Palette.ink2) }
            shortcuts
            if context.asksRPE { rpeRow }
            NumberPad(allowsPoint: entry.field == .weight) { entry.press($0) }
            PrimaryButton(commitTitle, systemImage: "checkmark", detail: nil, action: commit)
                .disabled(!entry.isComplete(needsWeight: loadsWeight))
        }
        .padding(.horizontal, Space.s4)
        .padding(.top, Space.s5)
        .padding(.bottom, Space.s2)
        .onGeometryChange(for: CGFloat.self) {
            $0.size.height
        } action: {
            height = $0
        }
        .presentationDetents([.height(height)])
        .presentationDragIndicator(.visible)
        .presentationBackground(Palette.surface2)
    }

    private var header: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(verbatim: title).font(.topsetHeadline).foregroundStyle(Palette.ink).lineLimit(1)
            Spacer(minLength: Space.s2)
            if let target = context.target {
                Text(verbatim: target).font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
        }
    }

    private var fields: some View {
        HStack(spacing: Space.s2) {
            if loadsWeight {
                EntryField(title: "Weight", text: entry.weight, unit: "lb", focused: entry.field == .weight) {
                    entry.focus(.weight)
                }
            }
            EntryField(
                title: timed ? "Seconds" : "Reps", text: entry.reps, unit: nil, focused: entry.field == .reps
            ) {
                entry.focus(.reps)
            }
        }
    }

    @ViewBuilder
    private var shortcuts: some View {
        HStack {
            if let last = context.lastTime {
                Text(verbatim: last).font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
            Spacer(minLength: Space.s2)
            if let previous = context.previous {
                Button("Same as set \(previous.label)") {
                    entry.fill(loadLb: previous.loadLb, reps: previous.reps)
                }
                .font(.topsetFootnote.weight(.semibold))
                .foregroundStyle(Palette.accentText)
                .frame(minHeight: HitTarget.min)
            }
        }
        .frame(minHeight: HitTarget.min)
    }

    private var rpeRow: some View {
        HStack(spacing: Space.s1) {
            Button {
                entry.focus(.rpe)
            } label: {
                Text("RPE").font(.topsetLabel)
                    .foregroundStyle(entry.field == .rpe ? Palette.accentText : Palette.ink2)
                    .frame(width: 34, alignment: .leading)
                    .frame(minHeight: HitTarget.min)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Type the RPE")
            ForEach(RPE.values, id: \.self) { value in
                Button {
                    entry.pick(rpe: value)
                } label: {
                    Text(verbatim: decimalText(value))
                        .numberStyle(.sm)
                        .foregroundStyle(entry.rpe == value ? Palette.onAccent : Palette.ink)
                        .frame(maxWidth: .infinity, minHeight: HitTarget.min)
                        .background(
                            entry.rpe == value ? Palette.accent : Palette.fillControl,
                            in: .rect(cornerRadius: Radius.sm))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("RPE \(decimalText(value)), \(RPE.reserveLabel(value))")
                .accessibilityAddTraits(entry.rpe == value ? .isSelected : [])
            }
        }
        .padding(Space.s1)
        .overlay {
            if entry.field == .rpe {
                RoundedRectangle(cornerRadius: Radius.md).strokeBorder(Palette.accentText, lineWidth: 1.5)
            }
        }
    }

    /// "Each side of a 45 lb bar: 45 + 25", while the weight is a barbell's.
    private var plates: String? {
        guard let gym = context.gym, let load = entry.loadLb else { return nil }
        return PlateMath.hint(loadLb: load, gym: gym)
    }

    private var title: String {
        let name = context.set.exercise?.name ?? ""
        return context.label == "W" ? "Warm-up · \(name)" : "Set \(context.label) · \(name)"
    }

    private var commitTitle: String {
        guard !context.set.isLogged else { return "Save" }
        return "Log set \(context.label)"
    }

    private func commit() {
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

    /// False for sets counted in reps or seconds alone, such as pull-ups or a plank.
    static func loadsWeight(_ set: WorkoutSet) -> Bool {
        guard let exercise = set.exercise.flatMap({ Catalog.exercise($0.exerciseID) }) else { return true }
        return exercise.tracking != .reps && exercise.tracking != .time
    }

    /// "Target 4–6 reps", from the plan the exercise started with.
    static func target(_ exercise: WorkoutExercise) -> String? {
        guard let range = exercise.repRange else { return nil }
        let low = Int(range.min)
        let high = Int(range.max)
        let reps = low == high ? "\(low)" : "\(low)–\(high)"
        return "Target \(reps) reps"
    }
}

/// One of the two numbers on the set sheet: a label over a big rounded value,
/// ringed in volt while the keypad types into it.
private struct EntryField: View {
    let title: LocalizedStringKey
    let text: String
    let unit: String?
    let focused: Bool
    let onFocus: () -> Void

    var body: some View {
        Button(action: onFocus) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.topsetFootnote.weight(.semibold)).foregroundStyle(Palette.ink2)
                HStack(alignment: .firstTextBaseline, spacing: Space.s1) {
                    Text(verbatim: text.isEmpty ? "–" : text)
                        .numberStyle(.xl)
                        .fontDesign(.rounded)
                        .monospacedDigit()
                        .foregroundStyle(text.isEmpty ? Palette.ink3 : Palette.ink)
                        .contentTransition(.numericText())
                    if let unit {
                        Text(verbatim: unit).font(.topsetHeadline).foregroundStyle(Palette.ink2)
                    }
                }
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, Space.s4)
            .padding(.vertical, Space.s3)
            .background(Palette.fillControl, in: .rect(cornerRadius: Radius.lg))
            .overlay {
                RoundedRectangle(cornerRadius: Radius.lg)
                    .strokeBorder(focused ? Palette.accentText : .clear, lineWidth: 2.5)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(title))
        .accessibilityValue(Text(verbatim: text.isEmpty ? "empty" : text + (unit.map { " \($0)" } ?? "")))
        .accessibilityAddTraits(focused ? .isSelected : [])
    }
}
