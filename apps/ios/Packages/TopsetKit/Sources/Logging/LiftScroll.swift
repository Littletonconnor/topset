import DesignSystem
import Store
import SwiftUI

/// One lift's page, scrolling up and down under the strip. The set you're on
/// sits in one card under the picture, so logging a set moves nothing.
struct LiftScroll<Content: View>: View {
    /// The set the keypad types into.
    let typingID: WorkoutSet.ID?
    /// The set asked about for a weight that looks mistyped; nil when none is.
    var askedID: WorkoutSet.ID?
    let putKeypadAway: () -> Void
    @ViewBuilder let content: Content

    /// The question came up and the lifter hasn't scrolled since.
    @State private var bringsQuestion = false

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
                guard phase == .interacting else { return }
                bringsQuestion = false
                putKeypadAway()
            }
            // Content passing under the strip stops at a crisp edge instead of showing through.
            .scrollEdgeEffectStyle(.hard, for: .top)
            // The set being typed stays in sight above the keypad, as a text
            // field does above the keyboard: when the keypad opens on a set or
            // moves to another, and again once the keypad has risen.
            .onChange(of: typingID) { showTypedSet(proxy) }
            .onScrollGeometryChange(for: CGFloat.self, of: \.contentInsets.bottom) { was, now in
                guard now > was else { return }
                showTypedSet(proxy)
                showQuestion(proxy)
            }
            // The question can come up below the screen, under the sets before it. It comes into sight once it is
            // asked, and again as the rest bar rises over the foot of the page.
            .onChange(of: askedID) { _, asked in
                bringsQuestion = asked != nil
                showQuestion(proxy)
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

    /// Scrolls the page the least it takes to show the question and its buttons, until the lifter scrolls it.
    private func showQuestion(_ proxy: ScrollViewProxy) {
        guard bringsQuestion, typingID == nil, let askedID else { return }
        Motion.animate(.scroll) { proxy.scrollTo(LoadCheck.place(askedID)) }
    }
}
