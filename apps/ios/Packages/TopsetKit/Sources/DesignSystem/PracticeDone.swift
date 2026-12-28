import SwiftUI

/// The end of the practice: what was tried goes on a bar, a lettered plate at
/// a time, and the clip follows once it is all there. With Reduce Motion the
/// bar is loaded from the start.
public struct PracticeDone<Buttons: View>: View {
    private let title: LocalizedStringKey
    private let detail: LocalizedStringKey
    private let plates: [LoadedBar.Plate]
    private let planned: Int
    private let light: TrailLight
    private let buttons: Buttons

    /// How many plates are on so far.
    @State private var loaded = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.isSettled) private var isSettled
    @AccessibilityFocusState private var titleFocused: Bool

    /// - Parameters:
    ///   - plates: what each plate says, "LOG", in the order they go on.
    ///   - planned: how many fill the bar.
    public init(
        _ title: LocalizedStringKey, detail: LocalizedStringKey, plates: [String], planned: Int,
        light: TrailLight = .init(at: .now), @ViewBuilder buttons: () -> Buttons
    ) {
        self.title = title
        self.detail = detail
        self.plates = plates.map { .init(color: .blue, name: $0) }
        self.planned = planned
        self.light = light
        self.buttons = buttons()
    }

    private var isStill: Bool { reduceMotion || isSettled }

    /// The ground, tall enough for the buttons.
    private var ground: CGFloat { 176 }

    public var body: some View {
        Group {
            if typeSize.isAccessibilitySize {
                ScrollView { words(title: Palette.ink, detail: Palette.ink2).padding(.horizontal, Space.s4) }
                    .scrollBounceBehavior(.basedOnSize)
                    .background(Palette.bg)
                    .safeAreaBar(edge: .bottom) { dock }
            } else {
                VStack(spacing: 0) {
                    words(title: light.ink, detail: light.ink).padding(.horizontal, Space.s5)
                    Spacer(minLength: Space.s4)
                    // The bar runs on past the screen's edge.
                    LoadedBar(
                        plates: Array(plates.prefix(isStill ? plates.count : loaded)), planned: planned,
                        leading: Space.s6
                    )
                    .frame(height: 264)
                    Spacer(minLength: Space.s4)
                    dock.frame(height: ground - Space.s6, alignment: .bottom).onSky(.night)
                }
                .background {
                    Landscape(
                        light: light, stage: .init(foot: ground, sun: CGPoint(x: 0.38, y: 0.63), radius: 0.42)
                    )
                    .ignoresSafeArea()
                }
            }
        }
        .task { await load() }
        .onAppear { titleFocused = true }
    }

    private func words(title ink: Color, detail quiet: Color) -> some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            Text(title).font(.topsetLargeTitle).foregroundStyle(ink)
                .accessibilityAddTraits(.isHeader)
                .accessibilityFocused($titleFocused)
            Text(detail).font(.topsetBody).foregroundStyle(quiet)
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, Space.s8)
    }

    private var dock: some View {
        VStack(spacing: Space.s2) { buttons }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s2)
    }

    private func load() async {
        guard !isStill else { return }
        for count in plates.indices {
            // Time to read the last plate's word before the next covers it.
            try? await Task.sleep(for: .milliseconds(count == 0 ? 400 : 550))
            guard !Task.isCancelled else { return }
            loaded = count + 1
        }
    }
}

#Preview {
    PracticeDone(
        "That's the basics", detail: "Next, get a program with your own lifts and weights.",
        plates: ["How to", "Log", "Rate", "Weight", "Swap"], planned: 5
    ) {
        PrimaryButton("Find my program", systemImage: "wand.and.stars") {}
        SecondaryButton("Done") {}
    }
    .frame(height: 760)
}
