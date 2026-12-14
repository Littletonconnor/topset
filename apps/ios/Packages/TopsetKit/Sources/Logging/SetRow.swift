import DesignSystem
import Store
import SwiftUI
import Training

/// One set in a lift's table: Set · Last time · lb · Reps · ✓. The set's
/// number sits in a disc, a warm-up's W in an outline. Today's plan is
/// already typed in, in grey, so the check logs it as shown; tap a number to
/// type over it. Effort rides on Reps as a small tag: the target in outline,
/// the RPE you logged in blue; tap it to change it. Press and hold for the
/// set's options.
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
    /// Logged with its check and its RPE still to ask: the tag on Reps says
    /// RPE in blue and opens the five RPE keys.
    let asksRPE: Bool
    /// The target RPE ("8", "7–8"), shown on Reps until one is logged.
    var targetRPE: String?
    let onRate: (Double) -> Void
    let onCheck: () -> Void
    let onEdit: (SetEntry.Field) -> Void
    let onOptions: () -> Void
    /// Swipe left to delete; nil turns the swipe off.
    var onDelete: (() -> Void)?
    /// The Set column: wider in a superset, for "1A".
    var labelWidth: CGFloat = SetTable.set
    /// A bodyweight lift logs reps alone (Reps takes the weight's room) or
    /// the weight added, "+25".
    var loadMode: LoadMode = .weight

    @State private var rating = false

    var body: some View {
        HStack(spacing: Space.s1) {
            badge
            if let last {
                Text(verbatim: last ?? "–")
                    .font(.topsetFootnote).monospacedDigit()
                    .foregroundStyle(Palette.ink2)
                    .lineLimit(1).minimumScaleFactor(0.8)
                    .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                Spacer(minLength: 0)
            }
            if timed {
                cell(set.reps.map { "\($0) s" } ?? "–", field: .reps)
                    .overlay(alignment: .topTrailing) { effort }
                    .frame(width: SetTable.load + SetTable.reps + Space.s1)
            } else if loadMode == .repsOnly {
                cell(set.reps.map(String.init) ?? "–", field: .reps)
                    .overlay(alignment: .topTrailing) { effort }
                    .frame(width: SetTable.load + SetTable.reps + Space.s1)
            } else {
                cell(loadCell, field: .weight).frame(width: SetTable.load)
                cell(set.reps.map(String.init) ?? "–", field: .reps)
                    .overlay(alignment: .topTrailing) { effort }
                    .frame(width: SetTable.reps)
            }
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

    private var ink: Color { phase == .done ? Palette.ink : Palette.ink2 }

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
                .frame(maxWidth: .infinity, minHeight: 36)
                .background(Palette.fillControl, in: .rect(cornerRadius: Radius.xs))
                .frame(minHeight: HitTarget.min)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }

    /// The set's number in a disc; a warm-up's W in an outline.
    private var badge: some View {
        let warmup = label.hasPrefix("W")
        return Text(verbatim: label)
            .font(.system(warmup ? .footnote : .callout, weight: .semibold)).monospacedDigit()
            .foregroundStyle(warmup ? Palette.ink2 : Palette.ink2)
            .lineLimit(1).minimumScaleFactor(0.7)
            .frame(width: min(labelWidth, 30), height: 30)
            .background(warmup ? Color.clear : Palette.fillControl, in: .capsule)
            .overlay {
                if warmup { Capsule().strokeBorder(Palette.fillControlStrong, lineWidth: 1.5) }
            }
            .frame(width: labelWidth)
            .accessibilityLabel(Text(warmup ? "Warm-up" : "Set \(label)"))
    }

    /// The small tag on Reps: RPE to ask in blue, the logged RPE in blue,
    /// or the target in outline. Warm-ups carry none.
    @ViewBuilder
    private var effort: some View {
        if asksRPE {
            Button {
                rating = true
            } label: {
                tag("RPE", filled: true)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Add RPE for set \(label)")
            .popover(isPresented: $rating, arrowEdge: .bottom) {
                RPEStrip(title: rpeTitle, warmUp: set.type == .warmup) { value in
                    rating = false
                    onRate(value)
                }
                .presentationCompactAdaptation(.popover)
            }
        } else if let text = set.rpe.map(decimalText) ?? (label.hasPrefix("W") ? nil : targetRPE) {
            Button {
                onEdit(.rpe)
            } label: {
                tag("@\(text)", filled: set.rpe != nil)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text(set.rpe == nil ? "Target RPE \(text)" : "RPE \(text)"))
        }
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

extension SetRow {
    /// "185"; on a bodyweight lift "+25", or a dash for bodyweight alone.
    fileprivate var loadCell: String {
        guard let load = set.loadLb else { return "–" }
        guard loadMode == .added else { return loadText(load) }
        return load > 0 ? "+\(loadText(load))" : "–"
    }

    /// "Set 1 · 240 × 4".
    fileprivate var rpeTitle: String {
        let which = label.hasPrefix("W") ? String(localized: "Warm-up") : String(localized: "Set \(label)")
        return "\(which) · \(WorkoutProgress.figure(of: set))"
    }
}

/// Column widths shared by the table header and its rows. Every column but
/// Last time is fixed, so the numbers line up row to row and card to card.
enum SetTable {
    static let set: CGFloat = 34
    /// The Set column in a superset, wide enough for "10B".
    static let supersetSet: CGFloat = 36
    static let load: CGFloat = 70
    static let reps: CGFloat = 64
    static let check: CGFloat = 40
}

extension SetRow {
    /// The RPE tag's look: filled blue once rated or asked, outlined for a target.
    func tag(_ text: String, filled: Bool) -> some View {
        Text(verbatim: text)
            .font(.caption2.weight(.bold)).monospacedDigit()
            .foregroundStyle(filled ? Palette.onAccent : Palette.ink2)
            .padding(.horizontal, 4)
            .frame(minHeight: 16)
            .background(filled ? Palette.accent : Palette.bg, in: .capsule)
            .overlay {
                if !filled { Capsule().strokeBorder(Palette.fillControlStrong, lineWidth: 1) }
            }
            // A 44 pt target that leans up and right, out of the row, so
            // most of the reps cell still opens reps. The tag itself stays
            // where it was: just over the cell's top-right corner.
            .offset(x: -6)
            .frame(width: HitTarget.min, height: HitTarget.min)
            .contentShape(.rect)
            .offset(x: 18, y: -12)
    }
}
