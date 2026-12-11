import SwiftUI

/// The only progress mark in Topset: the icon's three bars light up from the
/// bottom, then the volt top bar. Reserved for the few waits that are truly on
/// the network, such as signing in; features never show one (RFC 0008).
/// Under Reduce Motion the bars stay lit and still.
public struct StackLoader: View {
    private let tint: Color

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// - Parameter tint: the two lower bars; the top bar is always volt.
    public init(tint: Color = Palette.ink) {
        self.tint = tint
    }

    public var body: some View {
        TimelineView(.periodic(from: .now, by: Self.beat)) { context in
            let lit = reduceMotion ? 3 : Self.lit(at: context.date)
            VStack(spacing: 2.5) {
                bar(width: 10, fill: Palette.accent, on: lit >= 3)
                bar(width: 16, fill: tint, on: lit >= 2)
                bar(width: 22, fill: tint, on: lit >= 1)
            }
            .animation(.easeOut(duration: 0.18), value: lit)
        }
        .frame(width: 22, height: 17)
        .accessibilityHidden(true)
    }

    /// How many bars are lit at a moment: 0 to 3, then round again.
    static func lit(at date: Date) -> Int {
        Int(date.timeIntervalSinceReferenceDate / Self.beat) % 4
    }

    private static let beat: TimeInterval = 0.25

    private func bar(width: CGFloat, fill: Color, on: Bool) -> some View {
        Capsule().fill(fill).frame(width: width, height: 4).opacity(on ? 1 : 0.3)
    }
}

#Preview {
    VStack(spacing: Space.s6) {
        StackLoader()
        StackLoader(tint: Palette.onAccent)
            .padding()
            .background(Palette.accent, in: .rect(cornerRadius: Radius.md))
    }
    .padding()
    .background(Palette.bg)
}
