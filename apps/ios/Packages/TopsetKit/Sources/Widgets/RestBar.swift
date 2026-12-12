import DesignSystem
import SwiftUI

/// The rest as the system draws a timer: full when it starts, empty at zero.
/// The system animates it, so it keeps moving with the app closed, which is
/// why the Live Activity uses it. A timer, not a spinner.
struct RestBar: View {
    let span: ClosedRange<Date>

    init(span: ClosedRange<Date>) {
        self.span = span
    }

    var body: some View {
        ProgressView(timerInterval: span, countsDown: true) {
            EmptyView()
        } currentValueLabel: {
            EmptyView()
        }
        .progressViewStyle(.linear)
        .tint(Palette.accent)
        .labelsHidden()
    }
}

/// The rest as a small draining ring, for the Live Activity's corners and
/// the Dynamic Island.
struct RestRing: View {
    let span: ClosedRange<Date>
    let size: CGFloat

    init(span: ClosedRange<Date>, size: CGFloat) {
        self.span = span
        self.size = size
    }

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
