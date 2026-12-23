import Observation
import SwiftUI

/// The guide running over the app's own screens. The guide sets what the card
/// says and which control wears the ring; the screens under it read this to
/// draw both, and say what is open so the card can follow. Screens find it in
/// `\.practice`, which is nil everywhere else.
@Observable
public final class Practice {
    /// A control the guide can point at.
    public enum Target: Hashable, Sendable {
        case logSet, rateSet, nextTime, liftMenu, group, race, closeSteps, accept
    }

    /// Something open on a practice screen that changes what the card says.
    public enum Spot: Hashable, Sendable {
        case keypad, swapSheet, swapFromNowOn, resultSheet, groupSide, race, raceStepsClosed
    }

    /// What the floating card shows.
    public struct Card: Equatable, Sendable {
        /// "Practice · 1 of 6".
        public var step: String
        public var title: String
        public var text: String
        /// The page's thing was tried, so Next turns blue. Next works before that too.
        public var isTried: Bool
        public var hasBack: Bool
        /// "Next", or where the last page goes: "Open Today".
        public var next: String
        /// "Skip" or "Close"; nil on the last page, whose button already leaves.
        public var leave: String?

        public init(
            step: String, words: (title: String, text: String), isTried: Bool, hasBack: Bool, buttons: Buttons
        ) {
            self.step = step
            title = words.title
            text = words.text
            self.isTried = isTried
            self.hasBack = hasBack
            next = buttons.next
            leave = buttons.leave
        }

        /// The words on the card's two text buttons.
        public struct Buttons: Equatable, Sendable {
            public var next: String
            public var leave: String?

            public init(next: String, leave: String?) {
                self.next = next
                self.leave = leave
            }
        }
    }

    public var card: Card?
    public var target: Target?
    /// What is open now, and everything opened since the page turned.
    public private(set) var open: Set<Spot> = []
    public private(set) var visited: Set<Spot> = []
    public var onBack: () -> Void = {}
    public var onNext: () -> Void = {}
    public var onLeave: () -> Void = {}

    public init() {}

    public func isOpen(_ spot: Spot) -> Bool { open.contains(spot) }

    /// A screen opened or closed `spot`.
    public func set(_ spot: Spot, open isOpen: Bool) {
        guard isOpen != open.contains(spot) else { return }
        if isOpen {
            open.insert(spot)
            visited.insert(spot)
        } else {
            open.remove(spot)
        }
    }

    /// Forgets what was tried, for the next page.
    public func forgetVisits() {
        visited = open
    }

    // MARK: Sheets

    /// Closes the sheet over the practice screen, while one is up.
    @ObservationIgnored private var closeSheet: (() -> Void)?
    /// What waits for that sheet to be gone.
    @ObservationIgnored private var afterSheet: (() -> Void)?

    /// Runs `change` once no sheet is up, closing the one that is, so a page
    /// never turns with a sheet of the last one still on its way out.
    public func withoutSheet(_ change: @escaping () -> Void) {
        guard let closeSheet else { return change() }
        afterSheet = change
        closeSheet()
    }

    func sheetOpened(close: @escaping () -> Void) {
        closeSheet = close
    }

    func sheetClosed() {
        closeSheet = nil
        let change = afterSheet
        afterSheet = nil
        change?()
    }
}

extension EnvironmentValues {
    /// The guide over this screen; nil outside it, where every screen is the real one.
    @Entry public var practice: Practice?
}
