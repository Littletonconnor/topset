import SwiftUI

/// A few full-screen pages read one after another, a swipe or a tap apart: close and how far along at the top, that
/// page's buttons at the bottom. Its pages are `SkyStep`s.
public struct SkyTour<Step: Hashable, Page: View, Dock: View>: View {
    private let steps: [Step]
    @Binding private var step: Step
    private let light: (Step) -> TrailLight
    private let onClose: () -> Void
    private let page: (Step, StepPlace) -> Page
    private let dock: (Step) -> Dock

    /// - Parameters:
    ///   - light: each page's hour, so the day goes by as the lifter reads.
    ///   - dock: the buttons under a page, on its ground.
    public init(
        _ steps: [Step], at step: Binding<Step>, light: @escaping (Step) -> TrailLight, onClose: @escaping () -> Void,
        @ViewBuilder page: @escaping (Step, StepPlace) -> Page, @ViewBuilder dock: @escaping (Step) -> Dock
    ) {
        self.steps = steps
        _step = step
        self.light = light
        self.onClose = onClose
        self.page = page
        self.dock = dock
    }

    public var body: some View {
        let hour = light(step)
        GeometryReader { proxy in
            let bars = proxy.safeAreaInsets
            let place = StepPlace(
                top: bars.top, bottom: bars.bottom,
                size: CGSize(width: proxy.size.width, height: proxy.size.height + bars.top + bars.bottom))
            pages(place)
        }
        .safeAreaInset(edge: .top, spacing: 0) { top(hour) }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            dock(step)
                .padding(.horizontal, Space.s4)
                .padding(.top, Space.s2)
                .padding(.bottom, Space.s2)
        }
        .background(hour.ground)
        .environment(\.colorScheme, hour.scheme)
        // The status bar too, which reads the window and not the environment.
        .preferredColorScheme(hour.scheme)
        .cue(.selection, trigger: step)
    }

    private func pages(_ place: StepPlace) -> some View {
        ScrollView(.horizontal) {
            LazyHStack(spacing: 0) {
                ForEach(steps, id: \.self) { each in
                    page(each, place)
                        .frame(width: place.size.width, height: place.size.height)
                        .accessibilityHidden(each != step)
                }
            }
            .scrollTargetLayout()
        }
        .scrollTargetBehavior(.paging)
        .scrollPosition(id: Binding(get: { step }, set: { if let next = $0 { step = next } }))
        .scrollIndicators(.hidden)
        .scrollDisabled(steps.count < 2)
        .ignoresSafeArea()
    }

    private func top(_ hour: TrailLight) -> some View {
        HStack(spacing: Space.s4) {
            Button("Close", systemImage: "xmark", action: onClose)
                .labelStyle(.iconOnly)
                .buttonStyle(.glass)
                .buttonBorderShape(.circle)
                .controlSize(.large)
            if steps.count > 1 { progress(hour) } else { Spacer() }
        }
        .inFixedShape()
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s1)
    }

    private func progress(_ hour: TrailLight) -> some View {
        let shown = steps.firstIndex(of: step) ?? 0
        return HStack(spacing: Space.s1 + 2) {
            ForEach(steps.indices, id: \.self) { index in
                Capsule().fill(hour.ink.opacity(index <= shown ? 1 : 0.3)).frame(height: 5)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Page")
        .accessibilityValue("\(shown + 1) of \(steps.count)")
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: step = steps[min(shown + 1, steps.count - 1)]
            case .decrement: step = steps[max(shown - 1, 0)]
            @unknown default: break
            }
        }
    }
}
