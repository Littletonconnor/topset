import Store
import SwiftUI

/// When Home holds a Start above the tab bar.
extension TodayCard {
    /// At the accessibility text sizes the lifts run for screens, so Start
    /// leaves the card and Home holds it above the tab bar.
    static func pinsStart(_ today: HomeToday, at size: DynamicTypeSize) -> Bool {
        size.isAccessibilitySize && today.lineupDay != nil
    }

    /// With a workout to start and the card's own Start still further down, one
    /// is held in reach. It goes as that one scrolls into view.
    static func holdsStart(_ today: HomeToday, isBelow: Bool) -> Bool { isBelow && today.lineupDay != nil }
}
