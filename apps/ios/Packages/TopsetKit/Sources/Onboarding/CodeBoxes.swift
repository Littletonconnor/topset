import DesignSystem
import SwiftUI

/// A box for each digit, in two equal groups. They only draw the code: the text field
/// that takes the input sits under them, so iOS can fill it in from Mail.
struct CodeBoxes: View {
    enum Look: Equatable {
        case typing
        case wrong
        case accepted
    }

    let entry: CodeEntry
    let look: Look
    let isFocused: Bool

    var body: some View {
        HStack(spacing: entry.length > 6 ? 5 : 7) {
            ForEach(0..<entry.length, id: \.self) { index in
                box(index)
                if index == entry.length / 2 - 1 {
                    Capsule().fill(Palette.ink3).frame(width: 10, height: 3)
                }
            }
        }
        .frame(maxWidth: .infinity)
        .motion(.tap, value: look)
        .accessibilityHidden(true)
    }

    private func box(_ index: Int) -> some View {
        let digit = entry.digit(at: index)
        let isNext = look == .typing && isFocused && index == entry.digits.count
        return ZStack {
            RoundedRectangle(cornerRadius: 14, style: .continuous).fill(fill)
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(stroke(isNext: isNext), lineWidth: 2)
            if let digit {
                Text(verbatim: String(digit))
                    .numberStyle(.md)
                    .foregroundStyle(look == .accepted ? Palette.onAccent : Palette.ink)
                    .motionTransition(.pop(.center))
            } else if isNext {
                Caret()
            }
        }
        .frame(maxWidth: 52)
        .frame(height: 62)
        .shadow(color: isNext ? Palette.accentRing : .clear, radius: 6)
    }

    private var fill: Color {
        switch look {
        case .typing: Palette.surface1
        case .wrong: Palette.alert.opacity(0.12)
        case .accepted: Palette.accent
        }
    }

    private func stroke(isNext: Bool) -> Color {
        switch look {
        case .typing: isNext ? Palette.accent : .clear
        case .wrong: Palette.alert
        case .accepted: Palette.accent
        }
    }
}

/// The blinking insertion point in the next empty box. Still under Reduce Motion.
private struct Caret: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        if reduceMotion {
            bar
        } else {
            TimelineView(.periodic(from: .now, by: 0.5)) { context in
                bar.opacity(Int(context.date.timeIntervalSinceReferenceDate * 2) % 2 == 0 ? 1 : 0)
            }
        }
    }

    private var bar: some View {
        RoundedRectangle(cornerRadius: 1).fill(Palette.accentText).frame(width: 2, height: 26)
    }
}

extension View {
    /// A short side-to-side shake each time `trigger` changes, as for a wrong
    /// code. Still under Reduce Motion.
    func shake(on trigger: Int, enabled: Bool) -> some View {
        modifier(Shake(trigger: trigger, enabled: enabled))
    }
}

/// A concrete modifier rather than a generic `View` extension, so the
/// animator's closures capture only this Sendable struct's values.
private struct Shake: ViewModifier {
    let trigger: Int
    let enabled: Bool

    func body(content: Content) -> some View {
        let enabled = enabled
        return content.keyframeAnimator(initialValue: CGFloat.zero, trigger: trigger) { view, offset in
            view.offset(x: enabled ? offset : 0)
        } keyframes: { _ in
            KeyframeTrack {
                CubicKeyframe(10, duration: 0.06)
                CubicKeyframe(-8, duration: 0.08)
                CubicKeyframe(6, duration: 0.08)
                CubicKeyframe(-3, duration: 0.07)
                CubicKeyframe(0, duration: 0.07)
            }
        }
    }
}
