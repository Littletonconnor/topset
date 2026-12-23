import SwiftUI

/// The search field for your lifts. It trades places with the tab bar: scroll
/// down and the bar shrinks to a circle with the field beside it, under the
/// thumb; back at the top the whole bar covers it again. It sits under the
/// title instead where the bottom has no room for it (a workout or run is
/// riding beside the shrunken bar) or no drag to bring it (VoiceOver, Switch
/// Control).
struct LiftSearch: ViewModifier {
    @Binding var text: String
    /// The put-away workout or run holds the place beside the shrunken bar.
    let bottomTaken: Bool

    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @Environment(\.accessibilitySwitchControlEnabled) private var switchControl

    static let prompt: LocalizedStringKey = "Search your lifts"

    func body(content: Content) -> some View {
        if bottomTaken || voiceOver || switchControl {
            content.searchable(
                text: $text, placement: .navigationBarDrawer(displayMode: .always), prompt: Self.prompt)
        } else {
            content.modifier(LiftSearchBesideTabs(text: $text))
        }
    }
}

/// The field stays in the bottom bar, which iOS draws behind the tab bar.
/// Showing it only while the bar is shrunk doesn't work: iOS doesn't say when
/// that is, and moves a hidden field up under the title.
private struct LiftSearchBesideTabs: ViewModifier {
    @Binding var text: String
    /// The field has the keyboard or holds a search.
    @State private var searching = false

    /// As wide as the circle the tab bar shrinks to, so the field starts clear of it.
    private static let circle: CGFloat = 48

    func body(content: Content) -> some View {
        content
            .searchable(text: $text, isPresented: $searching, prompt: LiftSearch.prompt)
            .toolbar {
                ToolbarItem(placement: .bottomBar) {
                    Color.clear.frame(width: Self.circle, height: 1).accessibilityHidden(true)
                }
                .sharedBackgroundVisibility(.hidden)
                ToolbarSpacer(.fixed, placement: .bottomBar)
                DefaultToolbarItem(kind: .search, placement: .bottomBar)
            }
            // A search has the bottom to itself until it is closed.
            .toolbarVisibility(searching ? .hidden : .automatic, for: .tabBar)
    }
}
