import DesignSystem
import SwiftUI

/// A page that opens with its headline over a picture of the land, from the
/// very top of the screen, and goes on under it.
struct LeaderPage<Sky: View, Rest: View>: View {
    /// What the bar says.
    let title: String
    let light: TrailLight
    let backdrop: Backdrop
    /// Over a lifter the page is named only once the headline that names it is out of sight.
    var isNamedOnceScrolled = true
    /// The headline and what stands on the land.
    @ViewBuilder let sky: () -> Sky
    @ViewBuilder let rest: () -> Rest

    /// What the sky is part of.
    enum Backdrop {
        case land(Landscape.Stage)
        /// Someone doing this exercise.
        case lift(String)
        /// Everyone in a lane of their own, under the title.
        case track([Race.Side])
    }

    /// How much of the sky the track has under the words.
    static var trackHeight: CGFloat { 190 }

    @State private var isScrolled = false

    var body: some View {
        GeometryReader { proxy in
            let top = proxy.safeAreaInsets.top
            ScrollView {
                VStack(spacing: 0) {
                    VStack(spacing: Space.s4) { sky() }
                        .onSky(light)
                        .frame(maxWidth: .infinity)
                        .padding(.top, top + Space.s2)
                        .background { picture }
                    VStack(alignment: .leading, spacing: Space.s5) { rest() }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, Space.s4)
                        .padding(.vertical, Space.s4)
                }
            }
            .onScrollGeometryChange(for: Bool.self) { geometry in
                geometry.contentOffset.y + geometry.contentInsets.top > 24
            } action: { _, scrolled in
                isScrolled = scrolled
            }
            .overlay(alignment: .top) { bar(height: top) }
            // The sky runs up behind the bar, so the system's own edge would sit over it from the start.
            .scrollEdgeEffectHidden(true, for: .top)
            .clearStatusBar(on: light)
            .ignoresSafeArea(edges: .top)
        }
        .background(Palette.bg)
        .navigationTitle(Text(verbatim: title))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text(verbatim: title).font(.topsetHeadline).foregroundStyle(isScrolled ? Palette.ink : light.ink)
                    .maxLines(1).opacity(isNamed ? 1 : 0)
            }
        }
    }

    @ViewBuilder
    private var picture: some View {
        switch backdrop {
        case .land(let stage): Landscape(light: light, stage: stage)
        case .lift(let exerciseID): LiftScene(exerciseID, light: light, share: 0.6, tallest: 200)
        case .track(let sides):
            RacePicture(kind: .minutes, sides: sides, place: .underWords(height: Self.trackHeight), light: light)
        }
    }

    private var isNamed: Bool {
        switch backdrop {
        case .land: true
        case .lift: !isNamedOnceScrolled || isScrolled
        // Its title is in the sky already.
        case .track: isScrolled
        }
    }

    /// Behind the title and the buttons once the page scrolls under them.
    private func bar(height: CGFloat) -> some View {
        Rectangle().fill(.bar)
            .frame(height: height)
            .opacity(isScrolled ? 1 : 0)
            .motion(.fade, value: isScrolled)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

/// The first thing each way of ranking says, over its sky: what it ranks, then since when and how the lifter stands.
struct RankHeadline: View {
    let title: String
    let line: String
    let light: TrailLight

    var body: some View {
        VStack(spacing: 2) {
            Text(verbatim: title).font(.topsetTitle1).accessibilityAddTraits(.isHeader)
            Text(verbatim: line).font(.topsetCallout)
        }
        .foregroundStyle(light.ink)
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
        .padding(.horizontal, Space.s4)
        .accessibilityElement(children: .combine)
    }
}

/// The first thing one record or one lifter's shelf says, over its sky: what it counts, then the figure or how the
/// lifter stands.
struct LeaderHeadline: View {
    let measure: String
    let title: String
    let light: TrailLight

    /// The room under it for someone lifting, their plate clear of the words.
    static let overLifter: CGFloat = 232
    /// The room under it for the plate of an empty land, which its words stay above.
    static let overLand: CGFloat = 112

    var body: some View {
        VStack(spacing: 2) {
            Text(verbatim: measure).font(.topsetCallout.weight(.medium))
            Text(verbatim: title).font(.topsetTitle1).accessibilityAddTraits(.isHeader)
        }
        .onSky(light)
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
        .padding(.horizontal, Space.s4)
        .accessibilityElement(children: .combine)
    }
}

/// The one blue button at the foot of a leaderboard page.
struct LeaderButton: View {
    let title: String
    let systemImage: String
    let action: () -> Void

    var body: some View {
        PrimaryButton(title, systemImage: systemImage, detail: nil, action: action)
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s2)
    }
}
