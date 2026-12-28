import DesignSystem
import SwiftUI
import Training

/// The top of a live run: the lifter in the light of the hour, a swipe away
/// the week's trail with friends, and outdoors the map. It takes what the
/// figures under it leave, and nothing in it follows the clock, so it is drawn once.
struct LiveRunPicture: View {
    let track: RunTrack
    let activity: CardioActivity
    let light: TrailLight
    let pages: [LiveRunPage]
    @Binding var page: LiveRunPage
    /// The week's trail with friends, given the height the figures cover.
    let trail: ((CGFloat) -> AnyView)?

    /// How far the figures' panel comes up over the picture, so its round corners have the picture behind them.
    static let tuck = Radius.dock

    var body: some View {
        GeometryReader { proxy in
            swipe
                .background {
                    scenery(top: proxy.safeAreaInsets.top, height: proxy.size.height + proxy.safeAreaInsets.top)
                        .motion(.fade, value: page)
                        .ignoresSafeArea(edges: [.top, .horizontal])
                }
        }
        .overlay(alignment: .bottom) {
            if pages.count > 1 {
                PageDots(count: pages.count, page: pages.firstIndex(of: page) ?? 0, onPicture: page != .map) {
                    page = pages[$0]
                }
                .padding(.bottom, Self.tuck + Space.s3)
            }
        }
    }

    /// Only the swipe: the pictures are behind it, one at a time, so a map nobody looks at costs nothing.
    @ViewBuilder private var swipe: some View {
        if pages.count > 1 {
            TabView(selection: $page) {
                ForEach(pages, id: \.self) { Color.clear.contentShape(.rect).tag($0) }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
        } else {
            Color.clear
        }
    }

    private func scenery(top: CGFloat, height: CGFloat) -> some View {
        let header = top + HitTarget.min + Space.s3
        return ZStack {
            Palette.bg
            switch page {
            case .lifter:
                LiftScene(
                    activity.exerciseID, light: light, clear: clear(of: height), title: header
                )
                .clearStatusBar(on: light)
                .motionTransition(.fade)
            case .trail:
                if let trail {
                    trail(Self.tuck).clearStatusBar(on: light).motionTransition(.fade)
                }
            case .map:
                LiveRunMap(
                    track: track, covered: EdgeInsets(top: header, leading: 0, bottom: Self.tuck, trailing: 0)
                )
                .motionTransition(.fade)
            }
        }
    }

    /// What the panel and the dots cover, which the lifter stands above. In a short picture it is less, or
    /// the lifter would stand higher than the land.
    private func clear(of height: CGFloat) -> CGFloat {
        min(Self.tuck + (pages.count > 1 ? Space.s6 : Space.s2), height * 0.13)
    }
}

enum LiveRunPage: Hashable {
    case lifter, trail, map
}
