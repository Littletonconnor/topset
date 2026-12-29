import DesignSystem
import Foundation
import Store

/// The picture on a lift's page, worked out once for its range: the pins, and the words over and under them. Touching
/// a pin only looks it up, so nothing here is worked out again under the finger.
nonisolated struct SkyPicture: Equatable, Sendable {
    let lift: LiftDots
    let pins: LiftPins
    /// The pins as they are drawn.
    let drawn: [LoadPins.Pin]
    /// "Gold is what you added", at the end of the ground.
    let caption: String?
    /// The words while no pin is touched.
    let words: LiftSkyWords

    /// - Parameter friend: "Maya", on a friend's page.
    init(_ lift: LiftDots, over period: ExerciseScreen.Period, friend: String? = nil, now: Date = .now) {
        self.lift = lift
        pins = LiftPins(lift, over: period, now: now)
        drawn = pins.drawn()
        caption = pins.caption(friend: friend)
        words = LiftSkyWords(lift, now: now)
    }

    /// The words with a pin touched, or none.
    func words(touching pin: LiftPins.Pin.ID?, now: Date = .now) -> LiftSkyWords {
        guard let pin, pins.pins.indices.contains(pin) else { return words }
        return LiftSkyWords(lift, touched: pins.pins[pin], of: pins, now: now)
    }

    /// The pin a day's workout is on.
    func pin(on day: String) -> LiftPins.Pin.ID? {
        pins.pins.first { $0.dots.contains { LocalDate.string(for: $0.date) == day } }?.id
    }

    /// Works the picture out off the main actor.
    @concurrent
    static func make(_ lift: LiftDots, over period: ExerciseScreen.Period, friend: String? = nil) async -> SkyPicture {
        SkyPicture(lift, over: period, friend: friend)
    }
}
