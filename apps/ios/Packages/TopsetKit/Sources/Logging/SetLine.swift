import DesignSystem
import Store
import SwiftUI
import Training

/// One set in the page's list: its number, today's numbers with the RPE,
/// the same set last time, and a check. Tap the numbers to type them; press
/// and hold for the set's options.
struct SetLine: View {
    enum Phase {
        case upcoming, current, done
    }

    let set: WorkoutSet
    let label: String
    let phase: Phase
    /// "230 × 6": this set last time.
    let last: String?
    let timed: Bool
    let onCheck: () -> Void
    let onEdit: () -> Void
    let onOptions: () -> Void

    var body: some View {
        HStack(spacing: Space.s3) {
            HStack(spacing: Space.s3) {
                Text(verbatim: label)
                    .font(.topsetFootnote.weight(.bold)).monospacedDigit()
                    .foregroundStyle(phase == .current ? Palette.accentText : Palette.ink3)
                    .frame(width: 24, alignment: .leading)
                HStack(alignment: .firstTextBaseline, spacing: Space.s1) {
                    Text(verbatim: ExerciseReadout.set(loadLb: set.loadLb, reps: set.reps, timed: timed))
                        .numberStyle(.sm).fontDesign(.rounded)
                        .foregroundStyle(todayColor)
                    if let rpe = set.rpe, set.isLogged {
                        Text(verbatim: "@ \(decimalText(rpe))").font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Text(verbatim: last ?? "–")
                    .font(.topsetCallout).monospacedDigit().fontDesign(.rounded)
                    .foregroundStyle(Palette.ink3)
                    .frame(width: 92, alignment: .leading)
            }
            .contentShape(.rect)
            .onTapGesture(perform: onEdit)
            .onLongPressGesture(minimumDuration: 0.4, perform: onOptions)
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isButton)
            .accessibilityHint("Type the weight and reps")
            .accessibilityAction(named: "Options", onOptions)
            check
        }
        .padding(.horizontal, Space.s4)
        .frame(minHeight: HitTarget.gym)
    }

    private var todayColor: Color {
        switch phase {
        case .done: Palette.ink
        case .current: Palette.accentText
        case .upcoming: Palette.ink3
        }
    }

    private var check: some View {
        Button(action: onCheck) {
            ZStack {
                Circle()
                    .strokeBorder(set.isLogged ? .clear : Palette.ink3, lineWidth: 2)
                    .background(set.isLogged ? Palette.accent : .clear, in: .circle)
                if set.isLogged {
                    Image(systemName: "checkmark").font(.footnote.weight(.heavy)).foregroundStyle(Palette.onAccent)
                }
            }
            .frame(width: 30, height: 30)
            .frame(width: HitTarget.min, height: HitTarget.min)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(set.isLogged ? "Logged. Mark as not done" : "Log set \(label)"))
    }
}
