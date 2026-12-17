import DesignSystem
import SwiftUI

/// The rest as a draining ring, the way the Clock app draws a timer: full
/// when it starts, empty at zero. The system animates it, so it keeps moving
/// with the app closed, which is why the Live Activity uses it. With a timer
/// symbol inside on the Lock Screen; bare in the Dynamic Island.
struct RestRing: View {
    let span: ClosedRange<Date>
    let size: CGFloat
    var symbol = false

    init(span: ClosedRange<Date>, size: CGFloat, symbol: Bool = false) {
        self.span = span
        self.size = size
        self.symbol = symbol
    }

    var body: some View {
        ZStack {
            ProgressView(timerInterval: span, countsDown: true) {
                EmptyView()
            } currentValueLabel: {
                EmptyView()
            }
            .progressViewStyle(.circular)
            .tint(Palette.accentText)
            .labelsHidden()
            if symbol { TimerSymbol(size: size) }
        }
        .frame(width: size, height: size)
    }
}

/// The ring once the rest is over: full, so the eye goes to the set below it.
struct FullRing: View {
    let size: CGFloat

    var body: some View {
        ZStack {
            Circle().stroke(Palette.accentText, lineWidth: max(2.5, size * 0.09))
            TimerSymbol(size: size)
        }
        .padding(size * 0.05)
        .frame(width: size, height: size)
    }
}

/// The timer symbol inside a ring.
struct TimerSymbol: View {
    let size: CGFloat

    var body: some View {
        Image(systemName: "timer")
            .font(.system(size: size * 0.4, weight: .semibold))
            .foregroundStyle(Palette.accentText)
            .accessibilityHidden(true)
    }
}
