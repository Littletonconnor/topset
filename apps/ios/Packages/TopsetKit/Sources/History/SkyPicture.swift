import CoreGraphics
import Foundation

/// A lift's sky, worked out once for its dots and the page's width: where the
/// dots go, the dates under them and the words over them. Touching a dot only
/// looks that workout up, so nothing here is worked out again under the finger.
nonisolated struct SkyPicture: Equatable, Sendable {
    let lift: LiftDots
    let plot: SkyPlot
    let dates: SkyDates
    /// The words while no dot is touched.
    let words: LiftSkyWords
    /// The latest dot, which stands out while no other is touched.
    let mark: LiftDots.Dot?

    init(_ lift: LiftDots, width: CGFloat, now: Date = .now) {
        self.lift = lift
        plot = SkyPlot(lift, size: CGSize(width: width, height: SkyPlot.height))
        dates = SkyDates(lift, now: now)
        words = LiftSkyWords(lift, now: now)
        mark = lift.mark
    }

    /// The words with a dot touched, or none.
    func words(touching dot: LiftDots.Dot?) -> LiftSkyWords {
        dot.map { LiftSkyWords(lift, touched: $0) } ?? words
    }

    /// Works the picture out off the main actor.
    @concurrent
    static func make(_ lift: LiftDots, width: CGFloat) async -> SkyPicture {
        SkyPicture(lift, width: width)
    }
}
