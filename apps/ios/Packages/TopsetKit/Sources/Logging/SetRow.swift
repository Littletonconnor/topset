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
    let onCheck: () -> Void
    let onEdit: () -> Void
    let onOptions: () -> Void

    var body: some View {
        HStack(spacing: Space.s3) {
            numbers
                .contentShape(.rect)
                .onTapGesture(perform: onEdit)
                .onLongPressGesture(minimumDuration: 0.4, perform: onOptions)
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.isButton)
                .accessibilityHint("Changes the weight and reps")
                .accessibilityAction(named: "Options", onOptions)
            check
        }
        .padding(.leading, Space.s3)
        .padding(.trailing, Space.s1)
        .padding(.vertical, Space.s1)
        .background(state == .current ? Palette.surface2 : .clear, in: .rect(cornerRadius: Radius.lg))
        .overlay {
            if state == .current {
                RoundedRectangle(cornerRadius: Radius.lg).strokeBorder(Palette.accentRing, lineWidth: 1.5)
            }
        }
    }

    private var numbers: some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.s3) {
            Text(verbatim: label)
                .font(.topsetLabel)
                .foregroundStyle(state == .current ? Palette.accentText : Palette.ink2)
                .frame(width: 30, alignment: .leading)
            Text(verbatim: set.loadLb.map(poundsText) ?? "–")
                .numberStyle(.md)
                .frame(maxWidth: .infinity, alignment: .leading)
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(verbatim: set.reps.map(String.init) ?? "–").numberStyle(.md)
                if let rpe = set.rpe {
                    Text(verbatim: "@\(decimalText(rpe))")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(Palette.ink2)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .foregroundStyle(state == .done ? Palette.ink2 : Palette.ink)
        .opacity(state == .upcoming && set.type == .working ? 0.55 : 1)
    }

    private var check: some View {
        Button(action: onCheck) {
            Image(systemName: "checkmark")
                .font(.title3.weight(.bold))
                .foregroundStyle(checkInk)
                .frame(width: HitTarget.gym, height: HitTarget.gym)
                .background(checkFill, in: .rect(cornerRadius: Radius.md))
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
