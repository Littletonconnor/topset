import DesignSystem
import SwiftUI

/// The rest as a draining ring, the way the Clock app draws a timer: full
/// when it starts, empty at zero. The system animates it, so it keeps moving
/// with the app closed, which is why the Live Activity uses it.
struct RestRing: View {
    let span: ClosedRange<Date>
    let size: CGFloat

    var body: some View {
        ProgressView(timerInterval: span, countsDown: true) {
            EmptyView()
        } currentValueLabel: {
            EmptyView()
        }
        .progressViewStyle(.circular)
        .tint(Palette.accentText)
        .labelsHidden()
        .frame(width: size, height: size)
    }
}

/// The ring once the rest is over: full, so the eye goes to the set.
struct FullRing: View {
    let size: CGFloat

    var body: some View {
        Circle()
            .stroke(Palette.accentText, lineWidth: max(2.5, size * 0.07))
            .padding(size * 0.05)
            .frame(width: size, height: size)
    }
}
