import SwiftUI

/// The Stack mark's three bars without the tile. On a new best they light
/// gold from the top, one bar per tap of the haptic, 90 ms apart: the top set,
/// lit. On a finished workout they fill from the bottom. With Reduce Motion
/// they are lit from the start.
public struct StackBars: View {
    public enum Order: Sendable {
        case fromTop, fromBottom
    }

    private let size: CGFloat
    private let order: Order
    private let tint: Color
    private let still: Bool
    @State private var lit: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// - Parameter tint: the lit bars' colour: gold for a record, blue for a finished workout.
    /// - Parameter still: lit from the start, for a picture, which is drawn once and never animates.
    public init(size: CGFloat, order: Order = .fromTop, tint: Color = Palette.accent, still: Bool = false) {
        self.size = size
        self.order = order
        self.tint = tint
        self.still = still
        _lit = State(initialValue: still ? 3 : 0)
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: size * 0.1) {
            ForEach(0..<3, id: \.self) { bar in
                Capsule()
                    .fill(isLit(bar) ? tint : Palette.fillControl)
                    .frame(width: size * Self.widths[bar], height: size * 0.2)
            }
        }
        .frame(width: size, height: size)
        .motion(.tap, value: lit)
        .accessibilityHidden(true)
        .task {
            guard !reduceMotion, !still else {
                lit = 3
                return
            }
            for step in 1...3 {
                lit = step
                try? await Task.sleep(for: .milliseconds(90))
            }
        }
    }

    private func isLit(_ bar: Int) -> Bool {
        order == .fromTop ? bar < lit : bar >= 3 - lit
    }

    /// As on the icon: short at the top, longest at the bottom.
    private static let widths: [CGFloat] = [0.47, 0.73, 1]
}

#Preview {
    HStack(spacing: Space.s4) {
        StackBars(size: 28)
        StackBars(size: 44, order: .fromBottom)
    }
    .padding()
    .background(Palette.bg)
}
