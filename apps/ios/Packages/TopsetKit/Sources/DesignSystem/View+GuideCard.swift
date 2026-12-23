import SwiftUI
import UIKit

extension View {
    /// Floats the guide's card over this screen while the guide runs.
    public func guideCard() -> some View {
        modifier(PracticeCard())
    }

    /// The card inside a sheet, which covers the screen that opened it. Goes
    /// on the sheet's outermost view, so a page that turns can close it first.
    public func guideCardInSheet() -> some View {
        modifier(PracticeSheetCard())
    }

    /// The card over a real screen, not a practice one: the guide's last page,
    /// above the tab bar.
    public func guideCard(_ practice: Practice?) -> some View {
        modifier(GuideCardDock(practice: practice, overTabBar: true))
    }

    /// Lifts this screen's own bar, and the end of its scroll, over the
    /// guide's card. Goes inside the screen's navigation stack, after its bar:
    /// a stack passes no safe area in. Does nothing outside the guide.
    public func aboveGuideCard() -> some View {
        modifier(AboveGuideCard())
    }
}

extension EnvironmentValues {
    /// How much of the screen's foot the guide's card covers; 0 without one.
    @Entry fileprivate var guideCardHeight: CGFloat = 0
}

private struct AboveGuideCard: ViewModifier {
    @Environment(\.guideCardHeight) private var height

    func body(content: Content) -> some View {
        content.safeAreaPadding(.bottom, height)
    }
}

private struct PracticeCard: ViewModifier {
    @Environment(\.practice) private var practice

    @ViewBuilder
    func body(content: Content) -> some View {
        // Never changes while a screen is up, so the screen keeps its state.
        if let practice {
            content.modifier(GuideCardDock(practice: practice, overTabBar: false))
        } else {
            content
        }
    }
}

private struct PracticeSheetCard: ViewModifier {
    @Environment(\.practice) private var practice
    @Environment(\.dismiss) private var dismiss

    @ViewBuilder
    func body(content: Content) -> some View {
        if let practice {
            content
                .modifier(GuideCardDock(practice: practice, overTabBar: false))
                .onAppear { practice.sheetOpened { dismiss() } }
                .onDisappear { practice.sheetClosed() }
        } else {
            content
        }
    }
}

private struct GuideCardDock: ViewModifier {
    let practice: Practice?
    let overTabBar: Bool

    /// The system keyboard is up, as when searching for a lift: the card waits.
    @State private var isTyping = false
    @State private var cardHeight: CGFloat = 0

    /// The gap between the card and the screen's edges.
    private static let inset: CGFloat = 10
    /// Follows the iPhone's own corners at the bottom of the screen.
    private static let screenCorner: CGFloat = 46

    private var overKeypad: Bool { practice?.isOpen(.keypad) ?? false }

    private var isAtFoot: Bool { practice?.card != nil && !overKeypad && !isTyping }

    func body(content: Content) -> some View {
        content
            .environment(\.guideCardHeight, isAtFoot ? cardHeight + Space.s2 * (overTabBar ? 2 : 1) : 0)
            .overlay(alignment: .bottom) {
                if let practice, let card = practice.card, isAtFoot {
                    GuideCard(practice: practice, card: card)
                        .onGeometryChange(for: CGFloat.self) {
                            $0.size.height
                        } action: {
                            cardHeight = $0
                        }
                        .background { surface(followsScreen: !overTabBar) }
                        .environment(\.colorScheme, .dark)
                        .padding(.horizontal, Self.inset)
                        .padding(.bottom, overTabBar ? Space.s2 : 0)
                        .motionTransition(.slide(.bottom))
                }
            }
            .overlay(alignment: .top) {
                if let practice, let card = practice.card, overKeypad {
                    GuideCard(practice: practice, card: card, isCompact: true)
                        .background { surface(followsScreen: false) }
                        .environment(\.colorScheme, .dark)
                        .padding(.horizontal, Self.inset)
                        .motionTransition(.slide(.top))
                }
            }
            .motion(.enter, value: overKeypad)
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { _ in
                if practice != nil { isTyping = true }
            }
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in
                if practice != nil { isTyping = false }
            }
    }

    /// The card's shape, reaching past the home indicator to sit as close to
    /// the bottom of the screen as to its sides.
    private func surface(followsScreen: Bool) -> some View {
        GeometryReader { geometry in
            let reach = followsScreen ? max(0, geometry.safeAreaInsets.bottom - Self.inset) : 0
            let bottom = followsScreen ? Self.screenCorner : Radius.dock
            // Hills under the buttons, or only along the foot when there are none.
            GuideCardSky(hills: (overKeypad ? 30 : 84) + reach)
                .clipShape(
                    UnevenRoundedRectangle(
                        topLeadingRadius: Radius.dock, bottomLeadingRadius: bottom, bottomTrailingRadius: bottom,
                        topTrailingRadius: Radius.dock, style: .continuous)
                )
                .shadow(color: .black.opacity(0.24), radius: 18, y: 6)
                .frame(height: geometry.size.height + reach)
        }
    }
}
