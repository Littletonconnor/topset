import DesignSystem
import Store
import SwiftUI
import Training

/// The set you're on, opened up: "Set 2 of 4" on top with what it aims for at the
/// right ("4–6, RPE 7–8"), then a big field per number
/// (lb · Reps, a hold's Time, m · Time for a rower piece) with RPE last, and
/// a 72 pt check that logs it. Today's plan is already in the fields, at
/// full strength since it is what the lifter reads to load the bar, so the check logs it as shown; tap a field to type over it on the
/// keypad, which rings the field it types into. A set you're changing after
/// logging it says when it was logged and saves from the keypad instead. On a
/// hold the check runs the timer: 3-2-1 in the Time field, then it counts up
/// and fills toward the plan, and the stop square logs what was held. On a
/// barbell lift a line under the fields says what goes on each side, so the
/// bar can be loaded while resting. After a set well past its reps, one more
/// line offers to go heavier. At the largest text sizes the fields stack.
struct SetCard: View {
    let set: WorkoutSet
    let label: String
    /// "Set 2 of 4", "Warm-up 1 of 3", worked out with `label` by the page, which holds the lift's sets.
    let title: String
    let columns: SetColumns
    /// What the keypad holds while it types into this set.
    let typing: SetTyping?
    /// A working set that takes an RPE, as the effort setting asks.
    let takesRPE: Bool
    /// "Each side of a 45 lb bar: 45 + 25", on a barbell lift with a weight to load.
    var plates: String?
    /// "2 extra reps. Go heavier?", after a set well past its reps.
    var heavier: HeavierRow?
    /// The hold timer, while it runs on this set.
    let hold: HoldTimer?
    let actions: SetActions

    static let field: CGFloat = 72

    @Environment(\.effortScale) private var effort
    @Environment(\.plannedEffort) private var plannedEffort
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.setCardMoves) private var moves
    private var stacked: Bool { typeSize.isAccessibilitySize }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            header
            let row = stacked ? AnyLayout(VStackLayout(spacing: Space.s2)) : AnyLayout(HStackLayout(spacing: Space.s2))
            row {
                ForEach(Array(columns.columns.enumerated()), id: \.offset) { _, column in
                    numberField(column)
                }
                if takesRPE { rpeField }
                if !(typing != nil && set.isLogged) { check }
            }
            // The keypad says the same for the weight being typed.
            if let plates, typing == nil {
                Text(verbatim: plates)
                    .font(.topsetFootnote).monospacedDigit()
                    .foregroundStyle(Palette.ink2)
                    .padding(.horizontal, Space.s1)
            }
            if let heavier, typing == nil {
                heavier.motionTransition(.fade)
            }
        }
        .padding(Space.s3 + 2)
        .cardSurface()
        .motion(.tap, value: typing?.field)
        .setGestures(set, actions: actions)
        .onGeometryChange(for: CheckPlace.Span.self) {
            CheckPlace.Span($0)
        } action: {
            moves?.heard(set.id, $0)
        }
    }

    @ViewBuilder
    private func numberField(_ column: SetColumns.Column) -> some View {
        let field = SetEntry.Field(column)
        if column == .time, let hold {
            HoldCell(timer: hold, title: columns.title(column))
        } else {
            let typed = typing.map { $0.entry.display(field) }
            let own = columns.text(column, of: set.input) + (column == .reps && set.goesPastReps ? "+" : "")
            fieldBox(
                title: columns.title(column),
                value: typed.map { $0.isEmpty ? "–" : $0 } ?? own,
                planned: typed.map(\.isEmpty) ?? !set.isLogged,
                field: field)
        }
    }

    /// RPE: the logged or typed number, else a dash. Never the plan's target
    /// in grey: the check doesn't log an RPE nobody picked, so the field shows
    /// none. The target rings its keys on the RPE pad instead.
    private var rpeField: some View {
        let typed = typing.map { $0.entry.rpe.map(effort.value) ?? $0.entry.display(.rpe) }
        let logged = set.rpe.map(effort.value)
        let value = typed.flatMap { $0.isEmpty ? nil : $0 } ?? logged ?? "–"
        let planned = typed.map(\.isEmpty) ?? (logged == nil)
        return fieldBox(title: effort.title, value: value, planned: planned, field: .rpe)
            .frame(maxWidth: stacked ? .infinity : 80)
    }

    private func fieldBox(title: String, value: String, planned: Bool, field: SetEntry.Field) -> some View {
        let focused = typing?.field == field
        return Button {
            actions.edit(set, field)
        } label: {
            VStack(alignment: .leading, spacing: 0) {
                Text(verbatim: title)
                    .font(.topsetMicro)
                    .foregroundStyle(Palette.ink2)
                    .lineLimit(1).minimumScaleFactor(0.8)
                HStack(spacing: 2) {
                    Text(verbatim: value)
                        .numberStyle(.md)
                        // Grey only for a dash: a number to lift reads at arm's length.
                        .foregroundStyle(value == "–" ? Palette.ink2 : Palette.ink)
                        .contentTransition(.numericText())
                        .motion(.number, value: value)
                        .lineLimit(1).minimumScaleFactor(0.6)
                    if focused {
                        Capsule().fill(Palette.accentText).frame(width: 2.5, height: 28)
                            .accessibilityHidden(true)
                    }
                }
            }
            .padding(.horizontal, Space.s3)
            .padding(.vertical, stacked ? Space.s2 : 0)
            .frame(
                maxWidth: .infinity, minHeight: Self.field, maxHeight: stacked ? nil : Self.field, alignment: .leading
            )
            .background(Palette.fillControl, in: .rect(cornerRadius: Radius.md))
            .overlay {
                if focused { RoundedRectangle(cornerRadius: Radius.md).strokeBorder(Palette.accentText, lineWidth: 2) }
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(verbatim: "\(title) \(value)"))
        .accessibilityHint(Text(planned ? "Planned. Type to change" : "Type to change"))
        .accessibilityAddTraits(focused ? .isSelected : [])
    }

    /// Logs the set: off until it has what it needs while typing; a stop
    /// square while a hold runs.
    private var check: some View {
        let ready = typing?.canLog ?? true
        return Button {
            actions.check(set)
        } label: {
            Group {
                if hold != nil {
                    RoundedRectangle(cornerRadius: 5).fill(Palette.onAccent).frame(width: 22, height: 22)
                } else {
                    Image(systemName: "checkmark").font(.title.weight(.bold))
                }
            }
            .foregroundStyle(ready ? Palette.onAccent : Palette.ink3)
            .frame(minWidth: Self.field, maxWidth: stacked ? .infinity : Self.field)
            .frame(height: Self.field)
            // A circle at its own size, a full-width button when the fields stack.
            .background(ready ? Palette.accent : Palette.fillControl, in: .capsule)
            .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .disabled(!ready)
        .practiceRing(.logSet)
        .accessibilityLabel(Text(hold != nil ? "Stop and log set \(label)" : "Log set \(label)"))
    }
}

/// The card's top line.
extension SetCard {
    private var header: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(verbatim: title).font(.topsetHeadline).foregroundStyle(Palette.ink)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: Space.s2)
            if let detail {
                Text(verbatim: detail)
                    .font(.topsetFootnote.weight(.medium)).monospacedDigit()
                    .foregroundStyle(Palette.ink2)
                    .multilineTextAlignment(.trailing)
                    .lineLimit(stacked ? 2 : 1).minimumScaleFactor(0.85)
            }
        }
        .padding(.horizontal, Space.s1)
    }

    /// When a logged set was logged, while you change it; before that, what a
    /// working set aims for.
    private var detail: String? {
        guard typing != nil, let at = set.completedAt else {
            return set.type.isWork
                ? ExerciseReadout.aim(of: set, effort: plannedEffort) : nil
        }
        return String(localized: "Logged \(at.formatted(date: .omitted, time: .shortened))")
    }
}
