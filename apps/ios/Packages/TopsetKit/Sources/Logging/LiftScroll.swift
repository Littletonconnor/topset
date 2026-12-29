import DesignSystem
import Store
import SwiftUI

/// One lift's page, scrolling up and down under the strip. The set you're on
/// sits in one card under the picture, so logging a set moves nothing.
struct LiftScroll<Content: View>: View {
    /// The set the keypad types into.
    let typingID: WorkoutSet.ID?
    let putKeypadAway: () -> Void
    @ViewBuilder let content: Content

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                content
                    .padding(.horizontal, Space.s4)
                    .padding(.bottom, Space.s8)
                    // A tap on the page, off any field or button, puts the keypad away.
                    .contentShape(.rect)
                    .onTapGesture { putKeypadAway() }
            }
            .scrollIndicators(.hidden)
            // Scrolling the page puts the keypad away, as Messages does with its keyboard.
            .onScrollPhaseChange { _, phase in
                if phase == .interacting { putKeypadAway() }
            }
            // Content passing under the strip stops at a crisp edge instead of showing through.
            .scrollEdgeEffectStyle(.hard, for: .top)
            // The set being typed stays in sight above the keypad, as a text
            // field does above the keyboard: when the keypad opens on a set or
            // moves to another, and again once the keypad has risen.
            .onChange(of: typingID) { showTypedSet(proxy) }
            .onScrollGeometryChange(for: CGFloat.self, of: \.contentInsets.bottom) { was, now in
                if now > was { showTypedSet(proxy) }
            }
            // The check is at the foot of the set's card.
            .practiceScroll(to: .logSet) { proxy.scrollTo(SetCard.place, anchor: .bottom) }
        }
    }

    /// Scrolls the page the least it takes to show the whole card of the set
    /// being typed; a card already in sight stays where it is.
    private func showTypedSet(_ proxy: ScrollViewProxy) {
        guard typingID != nil else { return }
        Motion.animate(.scroll) { proxy.scrollTo(SetCard.place) }
    }
}
