import DesignSystem
import SwiftUI

/// What each of the two has done, side by side, or one under the other in the largest text.
struct RaceFigures: View {
    let kind: Race.Kind
    let sides: [Race.Side]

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
                            .maxLines(1)
                            .minimumScaleFactor(0.7)
                        Text(verbatim: RaceText.owner(side, kind: kind))
                            .font(.topsetFootnote)
                            .foregroundStyle(Palette.ink2)
                        if let start = RaceText.headStart(side) {
                            Text(verbatim: start).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityElement(children: .combine)
            }
        }
    }
}
