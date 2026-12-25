import Contracts
import DesignSystem
import SwiftUI

/// A lift's page, the lifter's own or a friend's: the sky with its dots from
/// the very top of the screen, then the rest on a page that slides up over the
/// ground. The range is a menu in the bar.
struct LiftSkyPage<Rest: View>: View {
    let exerciseID: String
    /// "Barbell Bench Press", or "Justin’s Back Squat".
    let title: String
    /// Nil while the workouts are being read.
    let lift: LiftDots?
    let isEmpty: Bool
    /// "Your first time", on the lifter's own.
    var emptyNote: String?
    @Binding var period: ExerciseScreen.Period
    /// The ranges to offer; the menu goes when there is nothing to choose.
    let periods: [ExerciseScreen.Period]
    @Binding var selected: LiftDots.Dot?
    @ViewBuilder let rest: Rest

    /// The lift's name has gone up under the bar, which takes over saying it.
    @State private var isScrolled = false
    /// The sky for `lift` at the page's width, kept so touching a dot never works it out again.
    @State private var picture: SkyPicture?
    private static var nameHeight: CGFloat { 40 }

    /// What the picture is worked out from.
    private struct Asked: Equatable {
        let lift: LiftDots?
        let width: CGFloat
    }

    var body: some View {
        let light = TrailLight(at: .now)
        GeometryReader { proxy in
            let bars = proxy.safeAreaInsets
            ScrollView {
                VStack(spacing: 0) {
                    LiftSkyScene(
                        exerciseID: exerciseID, title: title, picture: picture, isEmpty: isEmpty,
                        emptyNote: emptyNote,
                        place: .init(top: bars.top, margin: bars.leading, width: proxy.size.width), light: light,
                        selected: $selected)
                    page.padding(.top, -LiftSkyScene.tuck)
                }
            }
            .titleOnScroll(title, after: Self.nameHeight)
            .onScrollGeometryChange(for: Bool.self) { geometry in
                geometry.contentOffset.y + geometry.contentInsets.top > Self.nameHeight
            } action: { _, scrolled in
                isScrolled = scrolled
            }
            .clearStatusBar(on: light)
            .overlay(alignment: .top) { bar(height: bars.top).padding(.horizontal, -bars.leading) }
            // The sky runs up behind the bar, so the system's own edge would sit over it from the start.
            .scrollEdgeEffectHidden(true, for: .top)
            .ignoresSafeArea(edges: .top)
            .task(id: Asked(lift: lift, width: proxy.size.width)) { await draw(width: proxy.size.width) }
        }
        .background(Palette.bg)
        .toolbar {
            if !periods.isEmpty {
                ToolbarItem(placement: .topBarTrailing) { range }
            }
        }
    }

    private func draw(width: CGFloat) async {
        guard let lift else {
            picture = nil
            return
        }
        let fresh = await SkyPicture.make(lift, width: width)
        // Cancelled when the range changes, so a slow one never lands late.
        guard !Task.isCancelled else { return }
        picture = fresh
    }

    private var page: some View {
        VStack(alignment: .leading, spacing: Space.s4) { rest }
            // Full width from the first frame, before the history is read.
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, Space.s4)
            .padding(.top, Space.s4)
            .padding(.bottom, Space.s6)
            .background(
                Palette.bg, in: UnevenRoundedRectangle(topLeadingRadius: Radius.xl, topTrailingRadius: Radius.xl))
    }

    /// Behind the name and the buttons once the page scrolls under them.
    private func bar(height: CGFloat) -> some View {
        Rectangle().fill(.bar)
            .overlay(alignment: .bottom) { Divider().overlay(Palette.separator) }
            .frame(height: height)
            .opacity(isScrolled ? 1 : 0)
            .motion(.fade, value: isScrolled)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    private var range: some View {
        Menu {
            Picker("Range", selection: $period) {
                ForEach(periods) { Text(verbatim: $0.menuTitle).tag($0) }
            }
        } label: {
            HStack(spacing: Space.s1) {
                Text(verbatim: period.rawValue)
                Image(systemName: "chevron.down").imageScale(.small)
            }
            .font(.topsetBody.weight(.semibold))
        }
        .accessibilityLabel(Text("Range"))
        .accessibilityValue(Text(verbatim: period.words))
    }
}
