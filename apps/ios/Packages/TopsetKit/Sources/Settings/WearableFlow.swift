import DesignSystem
import SwiftUI

/// How a wearable reaches Topset, as one picture: it saves to Apple Health,
/// and Topset reads that. Stacked at the largest text sizes.
struct WearableFlow: View {
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let isStacked = typeSize.isAccessibilitySize
        let layout =
            isStacked
            ? AnyLayout(VStackLayout(spacing: Space.s3)) : AnyLayout(HStackLayout(alignment: .top, spacing: 0))
        VStack(spacing: Space.s3) {
            layout {
                stop("Your wearable") { symbol("applewatch", Palette.ink) }
                arrow(isStacked)
                stop("Apple Health") { symbol("heart.fill", Palette.dataHRV) }
                arrow(isStacked)
                stop("Topset") { StackMark(size: Self.side) }
            }
            Text("Apple Watch, Fitbit, Garmin, Whoop, Oura")
                .font(.topsetFootnote)
                .foregroundStyle(Palette.ink2)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            Text(
                "Your wearable saves to Apple Health, and Topset reads it there. Works with Apple Watch, Fitbit, Garmin, Whoop and Oura."
            ))
    }

    private static let side: CGFloat = 44

    private func stop(_ title: LocalizedStringKey, @ViewBuilder picture: () -> some View) -> some View {
        VStack(spacing: Space.s2) {
            picture().frame(width: Self.side, height: Self.side)
            Text(title)
                .font(.topsetCallout)
                .foregroundStyle(Palette.ink)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
    }

    private func symbol(_ name: String, _ color: Color) -> some View {
        Image(systemName: name).font(.topsetSymbolEmpty).foregroundStyle(color)
    }

    private func arrow(_ isStacked: Bool) -> some View {
        Image(systemName: isStacked ? "arrow.down" : "arrow.right")
            .font(.topsetHeadline)
            .foregroundStyle(Palette.ink2)
            .frame(minHeight: isStacked ? 0 : Self.side)
    }
}

#Preview {
    Form { WearableFlow() }
}
