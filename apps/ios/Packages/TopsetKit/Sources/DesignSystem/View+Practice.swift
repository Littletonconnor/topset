import SwiftUI

extension View {
    /// Tells the guide while something it talks about is open. Does nothing outside the guide.
    public func practiceSpot(_ spot: Practice.Spot, when isOpen: Bool = true) -> some View {
        modifier(PracticeSpotModifier(spot: spot, isOpen: isOpen))
    }

    /// Rings this control in blue while the guide points at it: a pulse, or a
    /// steady ring with Reduce Motion. A row takes it `inside` its edges, where
    /// a list would cut a ring drawn around it. Does nothing outside the guide, or for nil.
    public func practiceRing(
        _ target: Practice.Target?, in shape: some Shape = .capsule, inside: Bool = false
    ) -> some View {
        modifier(PracticeRing(target: target, shape: AnyShape(shape), inside: inside))
    }

    /// Keeps the end of this scroll clear of the guide's card. At the
    /// accessibility text sizes what the guide points at starts under the
    /// card, so `scroll` is asked to bring it into sight.
    public func practiceScroll(to target: Practice.Target, scroll: @escaping () -> Void) -> some View {
        modifier(PracticeScroll(target: target, scroll: scroll))
    }
}

private struct PracticeSpotModifier: ViewModifier {
    let spot: Practice.Spot
    let isOpen: Bool
    @Environment(\.practice) private var practice

    func body(content: Content) -> some View {
        content
            .onChange(of: isOpen, initial: true) { _, now in practice?.set(spot, open: now) }
            .onDisappear { practice?.set(spot, open: false) }
    }
}

private struct PracticeScroll: ViewModifier {
    let target: Practice.Target
    let scroll: () -> Void
    @Environment(\.practice) private var practice
    @Environment(\.dynamicTypeSize) private var typeSize

    func body(content: Content) -> some View {
        content
            .aboveGuideCard()
            .onChange(of: practice?.target, initial: true) { show() }
            // The card's height is known only once it is drawn.
            .onScrollGeometryChange(for: CGFloat.self, of: \.contentInsets.bottom) { was, now in
                if now > was { show() }
            }
    }

    private func show() {
        guard typeSize.isAccessibilitySize, practice?.target == target else { return }
        Motion.animate(.scroll) { scroll() }
    }
}

private struct PracticeRing: ViewModifier {
    let target: Practice.Target?
    let shape: AnyShape
    let inside: Bool
    @Environment(\.practice) private var practice
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// How far outside the control the ring sits.
    private static let gap: CGFloat = 5
    private static let beat: TimeInterval = 0.7

    func body(content: Content) -> some View {
        content.overlay {
            if let target, practice?.target == target {
                TimelineView(.periodic(from: .now, by: Self.beat)) { timeline in
                    let wide =
                        !reduceMotion
                        && Int(timeline.date.timeIntervalSinceReferenceDate / Self.beat).isMultiple(of: 2)
                    shape
                        .stroke(Palette.accent, lineWidth: 3)
                        .padding(inside ? 1.5 : wide ? -Self.gap - 4 : -Self.gap)
                        .opacity(wide ? 0.45 : 1)
                        .motion(.layout, value: wide)
                }
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }
        }
    }
}
