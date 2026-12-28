import SwiftUI
import UIKit

/// How views use the motion tokens. Every animation in the app goes through
/// one of these three, so each follows the tokens and Reduce Motion:
///
/// - `.motion(_:value:)` on a view, for a change that state drives.
/// - `Motion.animate(_:_:)` around a write a tap makes.
/// - `.motionTransition(_:)` on a view that is inserted or removed.
///
/// With Reduce Motion on, nothing slides, grows or scrolls by itself: layout
/// and scroll changes land at once, overlays fade, and taps and numbers keep
/// their short spring, which moves nothing across the screen.
extension Motion {
    /// The animation to run, or nil to change at once.
    public func resolved(reduced: Bool) -> Animation? {
        guard reduced else { return spring }
        switch self {
        case .layout, .weight, .scroll: return nil
        case .enter, .exit: return Motion.fade.spring
        case .tap, .number, .fade: return spring
        }
    }

    /// `withAnimation` with a token, for a change made in code.
    @MainActor
    @discardableResult
    public static func animate<Result>(_ motion: Motion, _ body: () throws -> Result) rethrows -> Result {
        try withAnimation(motion.resolved(reduced: UIAccessibility.isReduceMotionEnabled), body)
    }
}

/// How a view arrives and leaves.
public enum MotionTransition: Sendable {
    /// Fades in place.
    case fade
    /// Slides in from an edge as it fades: toasts and docks.
    case slide(Edge)
    /// Grows from a corner as it fades: a small badge or button.
    case pop(UnitPoint)
    /// Leaves to the left like a card off a deck; what was under it is there already.
    case deal
    /// One of a few in a row: comes in from the right as the one before leaves to the left.
    case next

    /// The transition, or a fade with Reduce Motion on.
    public func transition(reduced: Bool) -> AnyTransition {
        guard !reduced else { return .opacity }
        switch self {
        case .fade: return .opacity
        case .slide(let edge): return .move(edge: edge).combined(with: .opacity)
        case .pop(let anchor): return .scale(scale: 0.6, anchor: anchor).combined(with: .opacity)
        case .deal: return .asymmetric(insertion: .identity, removal: .move(edge: .leading).combined(with: .opacity))
        case .next:
            return .asymmetric(
                insertion: .move(edge: .trailing).combined(with: .opacity),
                removal: .move(edge: .leading).combined(with: .opacity))
        }
    }
}

extension View {
    /// Animates changes to `value` with a motion token, minding Reduce Motion.
    public func motion(_ motion: Motion, value: some Equatable) -> some View {
        modifier(MotionAnimation(motion: motion, value: value))
    }

    /// How this view is inserted and removed, minding Reduce Motion.
    public func motionTransition(_ kind: MotionTransition) -> some View {
        modifier(MotionTransitionModifier(kind: kind))
    }
}

private struct MotionAnimation<Value: Equatable>: ViewModifier {
    let motion: Motion
    let value: Value
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content.animation(motion.resolved(reduced: reduceMotion), value: value)
    }
}

private struct MotionTransitionModifier: ViewModifier {
    let kind: MotionTransition
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content.transition(kind.transition(reduced: reduceMotion))
    }
}
