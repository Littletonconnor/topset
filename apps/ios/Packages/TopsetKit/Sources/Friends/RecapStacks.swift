import DesignSystem
import SwiftUI

/// Days trained each week or month as stacks of plates, one plate a day, with the count over each and its
/// week or month under it. A week off keeps its place as an empty pin.
struct RecapStacks: View {
    struct Stack: Hashable {
        /// "Nov 2", or "N" for a year's November.
        let label: String
        let days: Int
    }

    let stacks: [Stack]
    /// The tallest stack's height.
    let height: CGFloat

    var body: some View {
        let thickness = PlateStack.thickness(most: stacks.map(\.days).max() ?? 1, in: height)
        return HStack(alignment: .bottom, spacing: Space.s2) {
            ForEach(Array(stacks.enumerated()), id: \.offset) { _, stack in
                VStack(spacing: Space.s1) {
                    Text(verbatim: "\(stack.days)").foregroundStyle(Palette.ink).monospacedDigit()
                        .opacity(stack.days == 0 ? 0 : 1)
                    PlateStack(stack.days, thickness: thickness)
                    Text(verbatim: stack.label).foregroundStyle(Palette.ink2)
                }
                .font(.topsetLabel)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .inFixedShape()
                .frame(maxWidth: .infinity)
            }
        }
    }
}

#Preview {
    RecapStacks(
        stacks: [3, 3, 4, 0, 2].enumerated().map {
            RecapStacks.Stack(label: "Nov \($0.offset * 7 + 2)", days: $0.element)
        },
        height: 72
    )
    .padding()
}
