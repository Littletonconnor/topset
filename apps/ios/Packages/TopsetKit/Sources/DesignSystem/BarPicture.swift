import SwiftUI

/// A bar with some of its plates on and, while one arrives, that one part of
/// the way. Two pictures: what is at rest, drawn once for each plate that
/// arrives, and the arriving plate over it, drawn on every frame of its slide.
/// A full bar has 26 plates, too many to draw again 120 times a second.
struct BarPicture: View {
    /// From the collar out.
    let plates: [BarPlate]
    /// How many workouts it has room for; 1 for a weight.
    let slots: Int
    let leading: CGFloat
    /// How many are on, with a part of one while it slides.
    let loaded: Double
    /// The clip goes on once the last plate is.
    var clipped = false

    var body: some View {
        let moment = BarMoment(loaded: loaded, of: plates.count)
        ZStack {
            RestingBar(
                plates: plates, slots: slots, leading: leading, settled: moment.settled,
                isLoading: moment.sliding > 0, clipped: clipped
            )
            .equatable()
            Canvas { context, size in
                guard moment.sliding > 0 else { return }
                BarPainter(layout: BarLayout(size: size, leading: leading, slots: slots), plates: plates)
                    .paintArriving(moment.settled, sliding: moment.sliding, in: context)
            }
        }
    }
}

/// How far the loading has got: whole plates on, and how much of the way the next one is.
struct BarMoment: Equatable {
    let settled: Int
    let sliding: Double

    init(loaded: Double, of count: Int) {
        settled = min(Int(loaded), count)
        sliding = settled < count ? loaded - Double(settled) : 0
    }
}

/// The bar and the plates that are on it. It knows only that a plate is on
/// its way, not how far, so it stays as drawn while one slides.
private struct RestingBar: View, Equatable {
    let plates: [BarPlate]
    let slots: Int
    let leading: CGFloat
    let settled: Int
    let isLoading: Bool
    let clipped: Bool

    var body: some View {
        Canvas { context, size in
            BarPainter(
                layout: BarLayout(size: size, leading: leading, slots: slots), plates: plates, clipped: clipped
            )
            .paintResting(settled, isLoading: isLoading, in: context)
        }
    }
}
