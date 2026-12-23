import DesignSystem
import SwiftUI

/// The search field for your lifts. It trades places with the tab bar: scroll
/// down and the bar shrinks to a circle with the field beside it, under the
/// thumb; scroll up and the whole bar is back. It sits under the title
/// instead where the bottom has no room for it (a workout or run is riding
/// beside the shrunken bar) or no drag to bring it (VoiceOver, Switch Control).
struct LiftSearch: ViewModifier {
    @Binding var text: String
    /// The put-away workout or run holds the place beside the shrunken bar.
    let bottomTaken: Bool

    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @Environment(\.accessibilitySwitchControlEnabled) private var switchControl

    func body(content: Content) -> some View {
        if bottomTaken || voiceOver || switchControl {
            content.searchable(
                text: $text, placement: .navigationBarDrawer(displayMode: .always), prompt: Self.prompt)
        } else {
            content.modifier(LiftSearchBesideTabs(text: $text))
        }
    }

    static let prompt: LocalizedStringKey = "Search your lifts"
}

private struct LiftSearchBesideTabs: ViewModifier {
    @Binding var text: String
    /// The field has the keyboard or holds a search.
    @State private var searching = false
    /// The tab bar is a circle: the last drag went down the page.
    @State private var barShrunk = false
    @State private var drag = PageDrag()

    /// The shrunken tab bar's circle, which the field starts clear of.
    private static let circle: CGFloat = 48

    func body(content: Content) -> some View {
        content
            .onScrollGeometryChange(for: PageDrag.Place.self) { page in
                PageDrag.Place(
                    offset: page.contentOffset.y + page.contentInsets.top,
                    end: page.contentSize.height + page.contentInsets.top + page.contentInsets.bottom
                        - page.containerSize.height)
            } action: { _, place in
                let down = drag.isDown(at: place)
                if down != barShrunk { barShrunk = down }
            }
            .searchable(text: $text, isPresented: $searching, prompt: LiftSearch.prompt)
            .toolbar {
                if !searching {
                    ToolbarItem(placement: .bottomBar) {
                        Color.clear.frame(width: Self.circle, height: 1).accessibilityHidden(true)
                    }
                    .sharedBackgroundVisibility(.hidden)
                    ToolbarSpacer(.fixed, placement: .bottomBar)
                }
                DefaultToolbarItem(kind: .search, placement: .bottomBar)
            }
            // Never behind the whole tab bar, which would cover the field and show its words through the glass.
            .toolbarVisibility(barShrunk || searching ? .visible : .hidden, for: .bottomBar)
            // A search has the bottom to itself until it is closed.
            .toolbarVisibility(searching ? .hidden : .automatic, for: .tabBar)
            .onChange(of: searching) { startOver() }
            .onDisappear { startOver() }
    }

    /// The tab bar comes back whole after a search, another page or another tab.
    private func startOver() {
        drag = PageDrag()
        barShrunk = false
    }
}
