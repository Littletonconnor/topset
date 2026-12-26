import DesignSystem
import SwiftUI

/// One thing Topset noticed, as its own picture: the lifter doing the lift in
/// the sky at this hour, with the lift's line as dots rising to them, or the
/// month as plates.
struct HighlightCard: View {
    let news: HomeHighlight

    @Environment(\.skyTime) private var skyTime

    var body: some View {
        switch news.picture {
        case .lift(let id, let points): scene(id, points)
        case .month(let month):
            PictureCard(height: MonthPicture.height, aside: MonthPicture.aside) {
                words
            } picture: {
                MonthPicture(month: month)
            }
        }
    }

    private func scene(_ id: String, _ points: [Double]) -> some View {
        let light = TrailLight(at: skyTime ?? .now)
        let hasDots = points.count > 1
        return PictureCard(
            height: RecordsWidget.height, foot: hasDots ? RisingDots.foot : 64, aside: 158, ink: light.ink
        ) {
            words
        } picture: {
            LiftScene(id, light: light, across: hasDots ? 0.8 : 0.77, tallest: 152)
                .overlay {
                    if hasDots { RisingDots(points, ink: light.ink, trailing: 154) }
                }
        }
    }

    private var words: some View {
        PictureWords(news.label, [news.figure], detail: news.detail, isNews: news.isToday)
    }
}

#Preview {
    HighlightCard(
        news: HomeHighlight(
            id: "strength-back-squat", label: "Back Squat", figure: .init("Up 11"),
            detail: "Est. max 283 · 12 weeks", picture: .lift("back-squat", points: [272, 274, 274, 278, 283]),
            route: .exercise(id: "back-squat"))
    )
    .padding()
    .background(Palette.bg)
}
