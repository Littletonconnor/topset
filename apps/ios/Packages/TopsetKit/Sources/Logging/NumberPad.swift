import DesignSystem
import SwiftUI

/// The keypad on the set sheet: 1 to 9, a decimal point for 2.5 lb plates, 0
/// and delete. Big keys, because hands are chalky and the phone is on the
/// floor. Each key ticks a light haptic.
struct NumberPad: View {
    /// False hides the decimal point, as reps are whole numbers.
    let allowsPoint: Bool
    let onKey: (SetEntry.Key) -> Void

    @State private var taps = 0
    private let columns = Array(repeating: GridItem(.flexible(), spacing: Space.s2), count: 3)

    var body: some View {
        LazyVGrid(columns: columns, spacing: Space.s2) {
            ForEach(1...9, id: \.self) { digit in
                key(.digit(digit)) { Text(verbatim: "\(digit)") }
            }
            if allowsPoint {
                key(.point, plain: true) { Text(verbatim: ".") }
                    .accessibilityLabel("Point")
            } else {
                Color.clear.frame(height: HitTarget.gym)
            }
            key(.digit(0)) { Text(verbatim: "0") }
            key(.delete, plain: true) { Image(systemName: "delete.left") }
                .accessibilityLabel("Delete")
        }
        .sensoryFeedback(.impact(weight: .light), trigger: taps)
    }

    private func key(_ key: SetEntry.Key, plain: Bool = false, @ViewBuilder label: () -> some View) -> some View {
        Button {
            taps += 1
            onKey(key)
        } label: {
            label()
                .font(.system(.title, design: .rounded, weight: .medium))
                .foregroundStyle(plain ? Palette.ink2 : Palette.ink)
                .frame(maxWidth: .infinity, minHeight: HitTarget.gym)
                .background(plain ? Color.clear : Palette.fillControl, in: .rect(cornerRadius: Radius.md))
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .buttonRepeatBehavior(key == .delete ? .enabled : .disabled)
    }
}
