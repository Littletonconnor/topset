import DesignSystem
import SwiftUI

/// The full bar with its week under it, on the page and on the picture it shares.
struct FullBarPicture: View {
    let full: FullBar

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(spacing: Space.s5) {
            VStack(spacing: Space.s1) {
                Text(verbatim: full.dates).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                Text("You loaded\nthe bar")
                    .font(.topsetLargeTitle)
                    .foregroundStyle(Palette.ink)
                    .multilineTextAlignment(.center)
            }
            .accessibilityElement(children: .combine)
            LoadedBar(plates: full.week.plates, planned: full.week.planned, leading: 34).frame(height: 270)
            let layout =
                typeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(spacing: Space.s4))
                : AnyLayout(HStackLayout(alignment: .top, spacing: Space.s2))
            layout {
                figure("\(full.week.done) of \(full.week.planned)", label: "workouts")
                if full.week.metres > 0 { figure(full.week.distance, label: "walked and run") }
                if full.week.bests > 0 {
                    figure("\(full.week.bests)", label: full.week.bests == 1 ? "new best" : "new bests")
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
