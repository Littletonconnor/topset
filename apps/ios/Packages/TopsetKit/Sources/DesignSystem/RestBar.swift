import SwiftUI

/// The rest's draining bar: full when the rest starts, empty at zero. The
/// system animates it, so it keeps moving with the app closed.
public struct RestBar: View {
    let span: ClosedRange<Date>

    public init(span: ClosedRange<Date>) {
        self.span = span
    }

    public var body: some View {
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
public struct RestRing: View {
    let span: ClosedRange<Date>
    let size: CGFloat

    public init(span: ClosedRange<Date>, size: CGFloat) {
        self.span = span
        self.size = size
    }

    public var body: some View {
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

/// A count done out of a total as a small ring, such as sets logged.
public struct CountRing: View {
    let done: Int
    let total: Int
    let size: CGFloat

    public init(done: Int, total: Int, size: CGFloat) {
        self.done = done
        self.total = total
        self.size = size
    }

    public var body: some View {
        ProgressView(value: Double(min(done, total)), total: Double(max(total, 1)))
            .progressViewStyle(.circular)
            .tint(Palette.accentText)
            .labelsHidden()
            .frame(width: size, height: size)
    }
}
