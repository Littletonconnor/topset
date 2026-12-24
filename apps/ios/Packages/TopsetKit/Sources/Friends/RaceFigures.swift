import DesignSystem
import SwiftUI

/// What each of the two has done, side by side, or one under the other in the largest text.
struct RaceFigures: View {
    let kind: Race.Kind
    let sides: [Race.Side]
    /// More under someone's figure, by their id: "First win".
    var details: [String: String] = [:]

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let layout =
            typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Space.s3))
            : AnyLayout(HStackLayout(alignment: .top, spacing: Space.s4))
        layout {
            ForEach(sides) { side in
                HStack(spacing: Space.s3) {
                    RaceFace(side: side)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: RaceText.figure(side, kind: kind))
                            .numberStyle(.md)
                            .foregroundStyle(Palette.ink)
                        Text(verbatim: line(side)).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityElement(children: .combine)
            }
        }
    }

    private func line(_ side: Race.Side) -> String {
        [RaceText.owner(side, kind: kind), details[side.id]].compactMap { $0 }.joined(separator: ", ")
    }
}
