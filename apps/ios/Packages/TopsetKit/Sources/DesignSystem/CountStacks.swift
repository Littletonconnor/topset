import SwiftUI

/// A count for each week as stacks of plates, oldest first, with the first
/// one's date and "Last" at the foot. It says nothing to VoiceOver: the words
/// over it do.
public struct CountStacks: View {
    private let values: [Double]
    private let first: String
    private let light: TrailLight

    public nonisolated static let height: CGFloat = 180
    /// A pin's most plates.
    nonisolated private static let most = 14.0
    /// What one plate can stand for, so the stacks stay easy to read.
    nonisolated private static let steps: [Double] = [1, 2, 5, 10, 20, 50, 100]

    /// - Parameter first: when the first count was: "Nov 2".
    public init(_ values: [Double], first: String, light: TrailLight = .init(at: .now)) {
        self.values = values
        self.first = first
        self.light = light
    }

    /// The plates on each pin, in step with the counts. Anything over nothing gets one.
    nonisolated static func plates(_ values: [Double]) -> [Int] {
        let top = values.max() ?? 0
        let step = steps.first { top / $0 <= most } ?? top / most
        return values.map { $0 > 0 ? max(1, Int(($0 / step).rounded())) : 0 }
    }

    public var body: some View {
        let plates = Self.plates(values)
        GeometryReader { proxy in
            let shape = StackShape(
                size: proxy.size, weeks: max(plates.count, 1), planned: max(plates.max() ?? 1, 1), share: 0.56,
                foot: 38)
            ZStack(alignment: .topLeading) {
                Canvas { context, _ in
                    StackPainter(shape: shape, done: plates, easy: [], isAhead: false, light: light)
                        .paint(in: context)
                }
                HStack {
                    Text(verbatim: first)
                    Spacer(minLength: Space.s2)
                    Text("Last")
                }
                .font(.topsetFootnote.weight(.semibold))
                .foregroundStyle(.white)
                .inFixedShape()
                .padding(.horizontal, Space.s4)
                .frame(height: shape.foot)
                .offset(y: shape.ground)
            }
        }
        .frame(height: Self.height)
        .clipped()
        .accessibilityHidden(true)
    }
}

#Preview {
    VStack {
        CountStacks([12, 11, 12, 10, 9, 6, 4, 2], first: "Nov 2", light: .day)
        CountStacks([42, 38, 0, 51], first: "Nov 2", light: .night)
    }
}
