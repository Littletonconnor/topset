import CoreGraphics

/// Where the open set's card sits on a lift's page, so the check stays under
/// the thumb: a logged set becomes a line above the card and would push the
/// next check down, and after a few sets under the rest timer. Plain numbers,
/// read only when a card changes, so a scroll redraws nothing.
@MainActor
final class CheckPlace {
    /// A card's top and height on screen.
    nonisolated struct Span: Hashable, Sendable {
        let top: CGFloat
        let height: CGFloat
        var bottom: CGFloat { top + height }
    }

    /// The scroll that puts a new card where the last one was.
    struct Move: Equatable {
        /// Where the card goes, from the top of the page's visible part (0) to its foot (1).
        let anchor: CGFloat
        /// How far the card had moved: the room the page needs under it to scroll that far.
        let shift: CGFloat
    }

    /// The page's visible part, clear of the strip and the dock.
    var page = Span(top: 0, height: 0)
    /// How much of its foot a message lies over for now: "Working sets now 145 lb" never covers the set it changed.
    var covered: CGFloat = 0
    private var card: (setID: String, span: Span)?
    /// Where the check has been since the lifter last scrolled.
    private var held: CGFloat?

    /// The open card, wherever it is drawn. A different set's card in place
    /// of the last answers how to put it back there; the same card moving
    /// answers nothing.
    func moved(_ setID: String, to span: Span) -> Move? {
        let last = card
        card = (setID, span)
        guard last?.setID != setID, let bottom = held ?? last?.span.bottom else { return nil }
        held = bottom
        return move(span, to: min(bottom, clear))
    }

    /// The scroll that lifts the open card off the message; nil when it is clear already.
    func uncover() -> Move? {
        guard covered > 0, let span = card?.span, span.bottom > clear else { return nil }
        return move(span, to: clear)
    }

    /// Where the page's clear part ends.
    private var clear: CGFloat { page.bottom - covered }

    private func move(_ span: Span, to bottom: CGFloat) -> Move? {
        Self.anchor(bottom: bottom, height: span.height, in: page).map {
            Move(anchor: $0, shift: span.bottom - bottom)
        }
    }

    /// The keypad moves the card about: once it is away, the next goes where the check was before it came up.
    func typing() {
        held = held ?? card?.span.bottom
        card = nil
    }

    /// The lifter scrolled: the next card is held where this one is by then.
    func letGo() {
        held = nil
        card = nil
    }

    /// The anchor that puts a card's foot at `bottom`, kept in sight; nil when
    /// the card is as tall as the page.
    nonisolated static func anchor(bottom: CGFloat, height: CGFloat, in page: Span) -> CGFloat? {
        let room = page.height - height
        guard room > 0 else { return nil }
        return min(1, max(0, (bottom - height - page.top) / room))
    }
}
