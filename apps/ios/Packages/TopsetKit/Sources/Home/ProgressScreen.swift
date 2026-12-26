import DesignSystem
import SwiftUI

/// Your progress, pushed from See all on Today: What changed, with every
/// finding and all the news, then Pinned, the lifter's own charts in full.
struct ProgressScreen: View {
    let changes: [ProgressItem]
    let actions: ProgressActions
    let pinned: PinnedSection

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s5) {
                if !changes.isEmpty {
                    TitledSection("What changed") {
                        ProgressCards(items: changes, data: pinned.data, actions: actions)
                    }
                }
                pinned
            }
            .padding(.horizontal, Space.s4)
            .padding(.top, Space.s2)
            .padding(.bottom, Space.s6)
            .containerRelativeFrame(.horizontal, alignment: .leading)
        }
        .swipeContainer()
        // Today's cards underneath are the ones a screen zooms out of; two cards never share one zoom.
        .environment(\.zoomNamespace, nil)
        .background(Palette.bg)
        .navigationTitle("Your progress")
    }
}
