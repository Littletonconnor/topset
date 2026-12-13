import DesignSystem
import Store
import SwiftUI
import Training

/// One set in an open exercise's table: Set · Last time · lb · Reps · RPE · ✓.
/// Today's plan is already typed in, in grey, so the check logs it as shown;
/// tap a number to type over it. Press and hold for the set's options.
struct SetRow: View {
    enum Phase {
        case upcoming, current, done
    }

    let set: WorkoutSet
    let label: String
    let phase: Phase
    /// "185 × 10 @ 8": the same set last time. Nil hides the column, as on
    /// a lift with no history; `.some(nil)` shows a dash for a set past the end.
    let last: String??
    let timed: Bool
    /// Logged with its check and its RPE still to ask: the RPE cell shows a
    /// blue tag that opens the five RPE keys.
    let asksRPE: Bool
    let onRate: (Double) -> Void
    let onCheck: () -> Void
    let onEdit: (SetEntry.Field) -> Void
    let onOptions: () -> Void
    /// Swipe left to delete; nil turns the swipe off.
    var onDelete: (() -> Void)?
    /// The Set column: wider in a superset, for "1A".
    var labelWidth: CGFloat = SetTable.set

    @State private var rating = false

    var body: some View {
        HStack(spacing: Space.s1) {
            Text(verbatim: label)
                .font(.topsetCallout.weight(.semibold)).monospacedDigit()
                .foregroundStyle(label.hasPrefix("W") ? Palette.caution : Palette.ink2)
                .frame(width: labelWidth)
            if let last {
                Text(verbatim: last ?? "–")
                    .font(.topsetFootnote).monospacedDigit()
                    .foregroundStyle(Palette.ink3)
                    .lineLimit(1).minimumScaleFactor(0.8)
                    .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                Spacer(minLength: 0)
            }
            if timed {
                cell(set.reps.map { "\($0) s" } ?? "–", field: .reps)
                    .frame(width: SetTable.load + SetTable.reps + Space.s1)
            } else {
                cell(set.loadLb.map { loadText($0) } ?? "–", field: .weight).frame(width: SetTable.load)
                cell(set.reps.map(String.init) ?? "–", field: .reps).frame(width: SetTable.reps)
            }
            Group {
                if asksRPE { rpeTag } else { cell(set.rpe.map(decimalText) ?? "–", field: .rpe) }
            }
            .frame(width: SetTable.rpe)
            check
        }
        .padding(.horizontal, Space.s1)
        .frame(minHeight: HitTarget.min + 2)
        .background(background, in: .rect(cornerRadius: Radius.sm))
        .overlay {
            if phase == .current {
                RoundedRectangle(cornerRadius: Radius.sm).strokeBorder(Palette.accentText, lineWidth: 1.5)
            }
        }
        .contentShape(.rect)
        // The fill, ring and check change together, as one tap's answer.
        .motion(.tap, value: phase)
        .modifier(SwipeToDelete(onDelete: onDelete))
        .onLongPressGesture(minimumDuration: 0.4, perform: onOptions)
        .accessibilityElement(children: .contain)
        .accessibilityAction(named: "Options", onOptions)
    }

    private var background: Color {
        phase == .done ? Palette.accentText.opacity(0.08) : .clear
    }

    private var ink: Color { phase == .done ? Palette.ink : Palette.ink3 }

    private func cell(_ text: String, field: SetEntry.Field) -> some View {
        Button {
            onEdit(field)
        } label: {
            Text(verbatim: text)
                .font(.system(.body, weight: phase == .done ? .semibold : .medium))
                .monospacedDigit()
                .contentTransition(.numericText())
                .motion(.number, value: text)
                .foregroundStyle(ink)
                .frame(maxWidth: .infinity, minHeight: HitTarget.min)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }

    private var rpeTag: some View {
        Button {
            rating = true
        } label: {
            Text("RPE")
                .font(.caption.weight(.bold))
                .foregroundStyle(Palette.onAccent)
                .frame(maxWidth: .infinity, minHeight: 28)
                .background(Palette.accent, in: .capsule)
                .frame(minHeight: HitTarget.min)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Add RPE for set \(label)")
        .popover(isPresented: $rating, arrowEdge: .bottom) {
            RPEStrip(title: rpeTitle) { value in
                rating = false
                onRate(value)
            }
            .presentationCompactAdaptation(.popover)
        }
    }

    /// "Set 1 · 240 × 4".
    private var rpeTitle: String {
        let which = label.hasPrefix("W") ? String(localized: "Warm-up") : String(localized: "Set \(label)")
        return "\(which) · \(WorkoutProgress.figure(of: set))"
    }

    private var check: some View {
        Button(action: onCheck) {
            Image(glyph: "checkmark")
                .font(.footnote.weight(.heavy))
                .foregroundStyle(set.isLogged ? Palette.onAccent : Palette.ink3)
                .frame(width: 32, height: 32)
                .background(set.isLogged ? Palette.accent : Palette.fillControl, in: .rect(cornerRadius: Radius.xs))
                .frame(width: SetTable.check, height: HitTarget.min)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(set.isLogged ? "Logged. Mark as not done" : "Log set \(label)"))
    }
}

/// Column widths shared by the table header and its rows. Every column but
/// Last time is fixed, so the numbers line up row to row and card to card.
enum SetTable {
    static let set: CGFloat = 28
    /// The Set column in a superset, wide enough for "10B".
    static let supersetSet: CGFloat = 36
    static let load: CGFloat = 62
    static let reps: CGFloat = 48
    static let rpe: CGFloat = 40
    static let check: CGFloat = 40
}
