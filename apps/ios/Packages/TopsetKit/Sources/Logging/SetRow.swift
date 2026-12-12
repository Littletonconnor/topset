import DesignSystem
import Store
import SwiftUI
import Training

/// One set in the live workout: label, weight, reps, and a 56 pt check that
/// logs it exactly as shown. Tap the numbers to change them; press and hold
/// for the set's options.
struct SetRow: View {
    enum Phase {
        case upcoming, current, done
    }

    let set: WorkoutSet
    let label: String
    let state: Phase
    /// "230 × 6": this set last time, shown faint under the numbers.
    let previous: String?
    let onCheck: () -> Void
    /// Opens the keypad on the weight or the reps, whichever was tapped.
    let onEdit: (SetEntry.Field) -> Void
    let onOptions: () -> Void

    var body: some View {
        HStack(spacing: Space.s3) {
            numbers
                .onLongPressGesture(minimumDuration: 0.4, perform: onOptions)
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.isButton)
                .accessibilityHint("Type the weight and reps")
                .accessibilityAction { onEdit(.weight) }
                .accessibilityAction(named: "Options", onOptions)
            check
        }
        .padding(.leading, Space.s3)
        .padding(.trailing, Space.s1)
        .padding(.vertical, Space.s1)
        .background(state == .current ? Palette.surface2 : .clear, in: .rect(cornerRadius: Radius.lg))
    }

    private var numbers: some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.s3) {
            Text(verbatim: label)
                .font(.topsetLabel)
                .foregroundStyle(state == .current ? Palette.accentText : Palette.ink2)
                .frame(width: 30, alignment: .leading)
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .firstTextBaseline, spacing: 3) {
                    Text(verbatim: set.loadLb.map(poundsText) ?? "–").numberStyle(.md).fontDesign(.rounded)
                    if set.loadLb != nil {
                        Text(verbatim: "lb").font(.topsetFootnote.weight(.semibold)).foregroundStyle(Palette.ink3)
                    }
                }
                if let previous {
                    Text(verbatim: "Last \(previous)").font(.topsetMicro).foregroundStyle(Palette.ink3)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(.rect)
            .onTapGesture { onEdit(.weight) }
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(verbatim: set.reps.map(String.init) ?? "–").numberStyle(.md).fontDesign(.rounded)
                if let rpe = set.rpe {
                    Text(verbatim: "@\(decimalText(rpe))")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(Palette.ink2)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(.rect)
            .onTapGesture { onEdit(.reps) }
        }
        .foregroundStyle(state == .done ? Palette.ink2 : Palette.ink)
        .opacity(state == .upcoming && set.type == .working ? 0.55 : 1)
    }

    private var check: some View {
        Button(action: onCheck) {
            Image(systemName: "checkmark")
                .font(.title3.weight(.bold))
                .foregroundStyle(checkInk)
                .frame(width: HitTarget.min, height: HitTarget.min)
                .background(checkFill, in: .circle)
                .frame(width: HitTarget.gym, height: HitTarget.gym)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(state == .done ? "Logged. Mark set \(label) as not done" : "Log set \(label)")
    }

    private var checkFill: Color {
        switch state {
        case .done: Palette.accent
        case .current: Palette.fillControlStrong
        case .upcoming: Palette.fillControl
        }
    }

    private var checkInk: Color {
        switch state {
        case .done: Palette.onAccent
        case .current: Palette.accentText
        case .upcoming: Palette.ink3
        }
    }
}
