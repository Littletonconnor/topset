import DesignSystem
import Store
import SwiftUI
import Training

/// A set folded to one line, for every set but the one you're on: its
/// number in a disc (a warm-up's W in an outline), the set as one figure
/// ("195 × 5"), the RPE you logged dim after it, and on the right a blue
/// check once it's logged or an open circle that logs it as planned. A
/// working set logged without its RPE says "Add RPE" in blue where the RPE
/// goes, which opens the RPE keys. Tap the line to type into the set; press and hold
/// for its menu, or hold and drag to move it.
struct SetLine: View {
    let set: WorkoutSet
    let label: String
    let columns: SetColumns
    /// Logged and its RPE still to ask.
    let asksRPE: Bool
    /// Today's best set of the lift: it rings gold with the Record tag.
    var isBest = false
    let actions: SetActions

    @Environment(\.effortScale) private var effort
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            line
            if set.loadInDoubt {
                LoadCheck(set: set, fix: { actions.edit(set, .weight) }, confirm: { actions.confirmLoad(set) })
                    .padding(.leading, Space.s1 + SetBadge.size + Space.s3)
                    .id(LoadCheck.place(set.id))
                    .motionTransition(.slide(.top))
            }
        }
        .motion(.layout, value: set.loadInDoubt)
    }

    private var line: some View {
        HStack(spacing: Space.s3) {
            SetBadge(label: label)
            words {
                figure
                if asksRPE { askButton }
            }
            if asksRPE { Spacer(minLength: 0) }
            if isBest {
                NewBestMark().motionTransition(.pop(.trailing))
            }
            check
        }
        .padding(.leading, Space.s1)
        .background {
            if isBest {
                RoundedRectangle(cornerRadius: Radius.sm)
                    .fill(Palette.recordShape.opacity(0.14))
                    .strokeBorder(Palette.recordShape, lineWidth: 1.5)
            }
        }
        .motion(.number, value: isBest)
        .contentShape(.rect)
        .motion(.tap, value: set.isLogged)
        .setGestures(set, actions: actions)
    }

    /// "Set 2, 195 × 5, RPE 8, logged".
    private var accessibilityText: String {
        let which = WorkoutProgress.title(ofLabel: label)
        var parts = [which, columns.figure(of: set.input)]
        if set.type != .warmup, let rpe = set.rpe { parts.append(effort.rated(rpe)) }
        if set.isLogged { parts.append(String(localized: "logged")) }
        if isBest { parts.append(String(localized: "new best")) }
        return parts.joined(separator: ", ")
    }

    /// The set and "Add RPE" side by side, or stacked where large text has no room for both on one line.
    private var words: AnyLayout {
        typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 0)) : AnyLayout(HStackLayout(spacing: Space.s3))
    }

    /// The weight and reps, and the RPE once there is one; a tap changes them.
    private var figure: some View {
        Button {
            actions.edit(set, set.isLogged ? Self.firstField(columns) : .weight)
        } label: {
            HStack(alignment: .firstTextBaseline, spacing: Space.s2) {
                Text(verbatim: columns.figure(of: set.input))
                    .foregroundStyle(set.isLogged ? Palette.ink : Palette.ink2)
                if set.type != .warmup, let rpe = set.rpe {
                    Text(verbatim: effort.rated(rpe)).foregroundStyle(Palette.ink2)
                }
            }
            .font(.topsetBody.weight(.medium)).monospacedDigit()
            .lineLimit(1).minimumScaleFactor(0.7)
            // "Add RPE" sits right after the set, where a logged RPE goes.
            .frame(maxWidth: asksRPE ? nil : .infinity, minHeight: HitTarget.min, alignment: .leading)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(accessibilityText))
        .accessibilityHint(Text("Edit set"))
    }

    private var askButton: some View {
        Button {
            actions.edit(set, .rpe)
        } label: {
            Text(verbatim: effort.ask)
                .font(.topsetBody.weight(.medium))
                .foregroundStyle(.tint)
                .maxLines(1)
                .padding(.horizontal, Space.s1)
                .frame(minHeight: HitTarget.min)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .practiceRing(.rateSet)
        .accessibilityLabel(Text("\(effort.ask) for set \(label)"))
    }

    /// A blue check once logged, a tap takes it back; an open circle before,
    /// a tap logs the set as planned.
    private var check: some View {
        Button {
            actions.check(set)
        } label: {
            Group {
                if set.isLogged {
                    Image(systemName: "checkmark").font(.body.weight(.bold)).foregroundStyle(Palette.accentText)
                } else {
                    Circle().strokeBorder(Palette.ink2, lineWidth: 1.5).frame(width: 22, height: 22)
                }
            }
            .frame(width: HitTarget.min, height: HitTarget.min)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(set.isLogged ? "Logged. Mark as not done" : "Log set \(label)"))
    }

    /// The field a tap on a logged line opens: its first number.
    static func firstField(_ columns: SetColumns) -> SetEntry.Field {
        columns.columns.first.map(SetEntry.Field.init) ?? .reps
    }
}

/// The set's number in a disc; a warm-up's W in an outline.
struct SetBadge: View {
    let label: String

    /// How wide and tall the disc is; Add set's plus stands in the same box.
    static let size: CGFloat = 26

    var body: some View {
        let warmup = label.hasPrefix("W")
        Text(verbatim: label)
            .font(.topsetLabel).monospacedDigit()
            .foregroundStyle(Palette.ink2)
            .lineLimit(1).minimumScaleFactor(0.7)
            // A mark, not the set's words: past this size it no longer fits its disc.
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
            .frame(minWidth: Self.size, minHeight: Self.size)
            .background(warmup ? Color.clear : Palette.fillControl, in: .capsule)
            .overlay {
                if warmup { Capsule().strokeBorder(Palette.fillControlStrong, lineWidth: 1.2) }
            }
            .accessibilityHidden(true)
    }
}

/// What a set's line or card can ask the workout for.
struct SetActions {
    /// The check: logs the set, or takes a logged one back.
    let check: (WorkoutSet) -> Void
    /// Opens the keypad on a number of the set.
    let edit: (WorkoutSet, SetEntry.Field) -> Void
    /// The lifter says a weight that looked mistyped is right.
    let confirmLoad: (WorkoutSet) -> Void
    /// The long press's menu.
    let menu: (WorkoutSet) -> SetMenu
    /// Sets dropped on a set; true when one moved.
    let drop: (_ items: [String], _ onto: WorkoutSet) -> Bool
}

extension View {
    /// A set's long press menu, and hold and drag to move it before another set.
    func setGestures(_ set: WorkoutSet, actions: SetActions) -> some View {
        contextMenu { actions.menu(set) }
            .draggable(LiftDrag.set(set.id))
            // The explicit return picks the overload that reports whether the drop
            // landed; iOS 26 adds one returning nothing, which would drop the answer.
            .dropDestination(for: String.self) { items, _ in
                return actions.drop(items, set)
            }
            .accessibilityElement(children: .contain)
    }
}
