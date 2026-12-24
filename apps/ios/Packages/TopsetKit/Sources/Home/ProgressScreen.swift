import DesignSystem
import SwiftUI

/// Your progress, pushed from See all on Today: What changed, with every
/// finding and all the news, then Pinned, the lifter's own charts in full.
struct ProgressScreen: View {
    let changes: [ProgressItem]
    let actions: ProgressActions
    let now: Date
    let pinned: PinnedSection

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s5) {
                if !changes.isEmpty {
                    TitledSection("What changed") {
                        ProgressCard(items: changes, actions: actions, now: now)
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
        // Today's rows underneath are the ones a screen zooms out of; two cards never share one zoom.
        .environment(\.zoomNamespace, nil)
        .background(Palette.bg)
        .navigationTitle("Your progress")
    }
}
