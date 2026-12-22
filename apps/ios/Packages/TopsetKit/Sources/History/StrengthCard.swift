import DesignSystem
import SwiftUI
import Training

/// Strength before there are sessions enough for a line: "About 326 lb",
/// and the range it is likely in or the set it came from.
struct StrengthCard: View {
    let aboutLb: Double
    let detail: String?

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: Space.s1) {
                HStack(alignment: .firstTextBaseline, spacing: Space.s1) {
                    Text("About").font(.topsetTitle3).foregroundStyle(Palette.ink)
                    Text(verbatim: loadText(aboutLb, whole: true)).numberStyle(.md).foregroundStyle(Palette.ink)
                    Text(verbatim: WeightUnit.current.symbol).font(.topsetHeadline).foregroundStyle(Palette.ink2)
                }
                if let detail {
                    Text(verbatim: detail)
                        .font(.topsetCallout.weight(.regular)).foregroundStyle(Palette.ink2)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .accessibilityElement(children: .combine)
        }
    }
}
