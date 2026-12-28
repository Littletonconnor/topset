import DesignSystem
import SwiftUI

/// The lifter's full bar with their week under it.
struct FullBarPicture: View {
    let full: FullBar

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(spacing: Space.s5) {
            VStack(spacing: Space.s1) {
                Text(verbatim: full.dates).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                Text("You filled\nyour bar")
                    .font(.topsetLargeTitle)
                    .foregroundStyle(Palette.ink)
                    .multilineTextAlignment(.center)
            }
            .accessibilityElement(children: .combine)
            LoadedBar(plates: full.bar.plates, planned: full.bar.room, leading: 34).frame(height: 270)
                .background { BarSky(light: TrailLight(at: .now), share: 1) }
                .clipShape(.rect(cornerRadius: Radius.xl))
            let layout =
                typeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(spacing: Space.s4))
                : AnyLayout(HStackLayout(alignment: .top, spacing: Space.s2))
            layout {
                figure(full.bar.count, label: "workouts")
                if full.metres > 0 { figure(FriendsText.distance(full.metres), label: "walked and run") }
                if full.bar.bests > 0 {
                    figure("\(full.bar.bests)", label: full.bar.bests == 1 ? "new best" : "new bests")
                }
            }
        }
    }

    private func figure(_ value: String, label: LocalizedStringKey) -> some View {
        VStack(spacing: 2) {
            Text(verbatim: value).numberStyle(.md).foregroundStyle(Palette.ink)
            Text(label).font(.topsetFootnote).foregroundStyle(Palette.ink2)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }
}
